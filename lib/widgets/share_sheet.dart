import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

/// Mobile share sheet for public product and seller shop URLs (WhatsApp,
/// social media, SMS, or direct link copy).
Future<void> showAmalShareSheet(
  BuildContext context, {
  required String title,
  required String shareText,
  required String url,
}) async {
  final fullMessage = '$shareText\n$url';
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AmalColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE4E9F2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link, size: 18, color: AmalColors.navy),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AmalColors.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: url));
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Link copied to clipboard'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      child: const Text('Copy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AmalColors.success,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        await launchUrl(
                          Uri.parse(
                            'https://wa.me/?text=${Uri.encodeComponent(fullMessage)}',
                          ),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      icon: const Icon(Icons.chat, size: 18),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        await launchUrl(
                          Uri.parse(
                            'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(url)}&quote=${Uri.encodeComponent(shareText)}',
                          ),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      icon: const Icon(Icons.public, size: 18),
                      label: const Text('Facebook'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        await launchUrl(
                          Uri.parse(
                            'https://x.com/intent/tweet?text=${Uri.encodeComponent(shareText)}&url=${Uri.encodeComponent(url)}',
                          ),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('X / Social'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        await launchUrl(
                          Uri(
                            scheme: 'sms',
                            queryParameters: {'body': fullMessage},
                          ),
                        );
                      },
                      icon: const Icon(Icons.sms_outlined, size: 18),
                      label: const Text('SMS'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
