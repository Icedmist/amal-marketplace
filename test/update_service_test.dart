import 'package:amal_marketplace/services/update_service.dart';
import 'package:amal_marketplace/widgets/update_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUpdateService implements UpdateService {
  _FakeUpdateService({this.available, this.version = '1.5.0'});

  final AppUpdateInfo? available;
  final String version;
  String? dismissed;
  bool performed = false;

  @override
  Future<String> currentVersion() async => version;

  @override
  Future<AppUpdateInfo?> checkForUpdate({bool ignoreDismissed = false}) async {
    if (!ignoreDismissed && dismissed == available?.latestVersion) return null;
    return available;
  }

  @override
  Future<bool> performUpdate(AppUpdateInfo info) async {
    performed = true;
    return true;
  }

  @override
  Future<void> dismissVersion(String version) async {
    dismissed = version;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('compareSemVer handles prefixes, build suffixes, and multi-digit segments', () {
    expect(compareSemVer('v1.5.0', '1.4.0+5'), greaterThan(0));
    expect(compareSemVer('1.10.0', '1.2.9'), greaterThan(0));
    expect(compareSemVer('1.5.0', 'v1.5.0+6'), 0);
    expect(compareSemVer('1.4.9', '1.5.0'), lessThan(0));
  });

  test('AmalUpdateService parses GitHub release APK asset and respects dismiss', () async {
    final service = AmalUpdateService(prefs: prefs);
    final payload = {
      'tag_name': 'v1.6.0',
      'html_url': 'https://github.com/Icedmist/amal-marketplace/releases/tag/v1.6.0',
      'body': 'New checkout improvements',
      'assets': [
        {
          'name': 'amal-v1.6.0.aab',
          'browser_download_url': 'https://example.com/amal-v1.6.0.aab',
        },
        {
          'name': 'amal-v1.6.0.apk',
          'browser_download_url': 'https://example.com/amal-v1.6.0.apk',
        },
      ],
    };

    final info = service.parseGithubRelease(payload, currentVersion: '1.5.0');
    expect(info, isNotNull);
    expect(info!.latestVersion, '1.6.0');
    expect(info.downloadUrl, 'https://example.com/amal-v1.6.0.apk');
    expect(info.source, UpdateSource.githubRelease);

    await service.dismissVersion('1.6.0');
    expect(
      service.parseGithubRelease(payload, currentVersion: '1.5.0'),
      isNull,
    );
    expect(
      service.parseGithubRelease(
        payload,
        currentVersion: '1.5.0',
        ignoreDismissed: true,
      ),
      isNotNull,
    );
  });

  testWidgets('checkAndPromptForUpdate opens dialog and triggers update', (
    tester,
  ) async {
    final fake = _FakeUpdateService(
      available: const AppUpdateInfo(
        currentVersion: '1.5.0',
        latestVersion: '1.6.0',
        source: UpdateSource.playStore,
        releaseNotes: 'Faster checkout and bug fixes.',
        flexibleAllowed: true,
      ),
    );

    await tester.pumpWidget(
      Provider<UpdateService>.value(
        value: fake,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => checkAndPromptForUpdate(context, manual: true),
                child: const Text('Check'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('v1.5.0  →  v1.6.0'), findsOneWidget);
    expect(find.text('Update now'), findsOneWidget);

    await tester.tap(find.text('Update now'));
    await tester.pumpAndSettle();
    expect(fake.performed, isTrue);
  });

  testWidgets('manual check shows up-to-date snackbar when no update exists', (
    tester,
  ) async {
    final fake = _FakeUpdateService(available: null, version: '1.5.0');

    await tester.pumpWidget(
      Provider<UpdateService>.value(
        value: fake,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => checkAndPromptForUpdate(context, manual: true),
                child: const Text('Check'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();

    expect(find.text('AMAL v1.5.0 is already up to date.'), findsOneWidget);
  });
}
