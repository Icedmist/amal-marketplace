import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/update_service.dart';
import '../theme/app_theme.dart';

/// Checks for an app update and displays the update dialog if a newer version
/// is available. When [manual] is true, displays a confirmation snackbar when
/// already up to date.
Future<void> checkAndPromptForUpdate(
  BuildContext context, {
  bool manual = false,
}) async {
  UpdateService service;
  try {
    service = context.read<UpdateService>();
  } catch (_) {
    return;
  }

  final info = await service.checkForUpdate(ignoreDismissed: manual);
  if (!context.mounted) return;

  if (info == null) {
    if (manual) {
      final version = await service.currentVersion();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AMAL v$version is already up to date.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return;
  }

  await showAmalUpdateDialog(context, info);
}

Future<void> showAmalUpdateDialog(
  BuildContext context,
  AppUpdateInfo info,
) async {
  var updating = false;
  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) {
        final isPlay = info.source == UpdateSource.playStore;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AmalColors.navy.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  color: AmalColors.navy,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Update available',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AmalColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'v${info.currentVersion}  →  v${info.latestVersion}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AmalColors.navy,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  info.releaseNotes?.trim().isNotEmpty == true
                      ? info.releaseNotes!.trim()
                      : 'A newer version of AMAL Market Link is ready with improvements and fixes.',
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AmalColors.muted,
                    height: 1.45,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: updating
                  ? null
                  : () async {
                      await context.read<UpdateService>().dismissVersion(
                        info.latestVersion,
                      );
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                    },
              child: const Text('Later'),
            ),
            ElevatedButton.icon(
              onPressed: updating
                  ? null
                  : () async {
                      setState(() => updating = true);
                      final started = await context
                          .read<UpdateService>()
                          .performUpdate(info);
                      if (!dialogCtx.mounted) return;
                      Navigator.of(dialogCtx).pop();
                      if (!started && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not start the update. Please try again.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
              icon: updating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isPlay ? Icons.shop_outlined : Icons.download_rounded,
                      size: 18,
                    ),
              label: Text(isPlay ? 'Update now' : 'Download update'),
            ),
          ],
        );
      },
    ),
  );
}
