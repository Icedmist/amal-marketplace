import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

enum UpdateSource { playStore, githubRelease }

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.source,
    this.releaseNotes,
    this.downloadUrl,
    this.releasePageUrl,
    this.immediateAllowed = false,
    this.flexibleAllowed = false,
  });

  final String currentVersion;
  final String latestVersion;
  final UpdateSource source;
  final String? releaseNotes;
  final String? downloadUrl;
  final String? releasePageUrl;
  final bool immediateAllowed;
  final bool flexibleAllowed;
}

/// Compares two semantic version strings (e.g. `v1.5.0` vs `1.4.0+5`).
/// Returns positive if [a] > [b], negative if [a] < [b], and 0 if equal.
int compareSemVer(String a, String b) {
  List<int> parse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
    final parts = cleaned.split('.');
    return List<int>.generate(
      3,
      (i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
    );
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
  }
  return 0;
}

/// Cleans release notes for end users by removing Markdown headings,
/// commit/PR links, author handles, and internal engineering jargon.
String? sanitizeReleaseNotes(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final lines = raw.split('\n');
  final cleaned = <String>[];
  final techWords = RegExp(
    r'\b(supabase|github|play\s*core|proguard|keystore|r8|workflow|ci/cd|flutter|dart|agp|gradle)\b',
    caseSensitive: false,
  );

  for (var line in lines) {
    line = line.trim();
    if (line.isEmpty) continue;
    // Skip Markdown headers like "## What's Changed" and Full Changelog links
    if (line.startsWith('#')) continue;
    if (line.toLowerCase().contains('full changelog')) continue;
    // Strip "by @user in https://github.com/..." suffixes
    line = line.replaceAll(
      RegExp(r'\s+by\s+@[A-Za-z0-9_-]+\s+in\s+https?://\S+', caseSensitive: false),
      '',
    );
    // Strip remaining bare GitHub / PR URLs and markdown link syntax
    line = line.replaceAll(RegExp(r'https?://\S+'), '');
    line = line.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    line = line.replaceAll(RegExp(r'`([^`]+)`'), r'$1');
    // Normalize bullet prefix
    line = line.replaceFirst(RegExp(r'^[-*•]\s*'), '• ');
    // Strip conventional commit prefixes like "feat: " or "fix(ui): "
    line = line.replaceFirst(
      RegExp(r'^(•\s*)?(feat|fix|chore|refactor|docs|test|ci)(\([^)]*\))?:\s*',
          caseSensitive: false),
      r'$1',
    );
    line = line.trim();
    if (line.isEmpty || line == '•') continue;
    if (techWords.hasMatch(line)) continue;
    cleaned.add(line);
    if (cleaned.length >= 6) break;
  }

  if (cleaned.isEmpty) return null;
  return cleaned.join('\n');
}

abstract class UpdateService {
  Future<String> currentVersion();

  Future<AppUpdateInfo?> checkForUpdate({bool ignoreDismissed = false});

  Future<bool> performUpdate(AppUpdateInfo info);

  Future<void> dismissVersion(String version);
}

class AmalUpdateService implements UpdateService {
  AmalUpdateService({
    required this.prefs,
    http.Client? httpClient,
    String githubOwner = 'Icedmist',
    String githubRepo = 'amal-marketplace',
  }) : _http = httpClient ?? http.Client(),
       _releasesUrl =
           'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  static const _dismissedVersionKey = 'amal_dismissed_update_version_v1';

  final SharedPreferences prefs;
  final http.Client _http;
  final String _releasesUrl;

  String? _cachedVersion;

  @override
  Future<String> currentVersion() async {
    if (_cachedVersion != null) return _cachedVersion!;
    try {
      final info = await PackageInfo.fromPlatform();
      _cachedVersion = info.version;
      return info.version;
    } catch (_) {
      return '1.6.0';
    }
  }

  @override
  Future<void> dismissVersion(String version) async {
    await prefs.setString(_dismissedVersionKey, version.trim());
  }

  bool _isDismissed(String version) {
    final dismissed = prefs.getString(_dismissedVersionKey);
    if (dismissed == null || dismissed.isEmpty) return false;
    return compareSemVer(dismissed, version) >= 0;
  }

  @override
  Future<AppUpdateInfo?> checkForUpdate({bool ignoreDismissed = false}) async {
    final current = await currentVersion();

    // 1. Prefer Google Play Core In-App Updates when installed via Google Play.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final playInfo = await InAppUpdate.checkForUpdate();
        if (playInfo.updateAvailability == UpdateAvailability.updateAvailable) {
          final latestLabel = playInfo.availableVersionCode != null
              ? 'build ${playInfo.availableVersionCode}'
              : 'latest';
          if (!ignoreDismissed &&
              prefs.getString(_dismissedVersionKey) == latestLabel) {
            return null;
          }
          return AppUpdateInfo(
            currentVersion: current,
            latestVersion: latestLabel,
            source: UpdateSource.playStore,
            releaseNotes:
                'A newer version of AMAL Market Link is ready on Google Play.',
            immediateAllowed: playInfo.immediateUpdateAllowed,
            flexibleAllowed: playInfo.flexibleUpdateAllowed,
          );
        }
        // Play Store responded cleanly with "up to date" — do not bypass Play.
        return null;
      } catch (_) {
        // Sideloaded / direct APK install outside Play Store: fall through to
        // GitHub Releases check below.
      }
    }

    // 2. GitHub Releases check for direct-download Android APKs.
    try {
      final response = await _http
          .get(
            Uri.parse(_releasesUrl),
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      return parseGithubRelease(
        decoded,
        currentVersion: current,
        ignoreDismissed: ignoreDismissed,
      );
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  AppUpdateInfo? parseGithubRelease(
    Map<String, dynamic> json, {
    required String currentVersion,
    bool ignoreDismissed = false,
  }) {
    final tag = '${json['tag_name'] ?? ''}'.trim();
    if (tag.isEmpty) return null;
    final cleanLatest = tag.replaceFirst(RegExp(r'^[vV]'), '');
    if (compareSemVer(cleanLatest, currentVersion) <= 0) return null;
    if (!ignoreDismissed && _isDismissed(cleanLatest)) return null;

    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets.whereType<Map>()) {
        final name = '${asset['name'] ?? ''}'.toLowerCase();
        final url = '${asset['browser_download_url'] ?? ''}'.trim();
        if (name.endsWith('.apk') && url.isNotEmpty) {
          apkUrl = url;
          break;
        }
      }
    }

    final htmlUrl = '${json['html_url'] ?? ''}'.trim();
    final body = sanitizeReleaseNotes('${json['body'] ?? ''}');
    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: cleanLatest,
      source: UpdateSource.githubRelease,
      releaseNotes: body,
      downloadUrl: apkUrl ?? (htmlUrl.isEmpty ? null : htmlUrl),
      releasePageUrl: htmlUrl.isEmpty ? null : htmlUrl,
    );
  }

  @override
  Future<bool> performUpdate(AppUpdateInfo info) async {
    if (info.source == UpdateSource.playStore) {
      try {
        if (info.flexibleAllowed) {
          final result = await InAppUpdate.startFlexibleUpdate();
          if (result == AppUpdateResult.success) {
            await InAppUpdate.completeFlexibleUpdate();
            return true;
          }
          return false;
        }
        if (info.immediateAllowed) {
          final result = await InAppUpdate.performImmediateUpdate();
          return result == AppUpdateResult.success;
        }
      } catch (_) {
        // Fall back to opening the Play Store listing.
      }
      return launchUrl(
        Uri.parse(
          'https://play.google.com/store/apps/details?id=com.ahmadmarketlink.amal_marketplace',
        ),
        mode: LaunchMode.externalApplication,
      );
    }

    final target = info.downloadUrl ?? info.releasePageUrl;
    if (target == null || target.isEmpty) return false;
    return launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
  }
}
