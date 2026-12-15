import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateInfo {
  final String tagName;
  final int buildNumber;
  final String notes;
  final String apkUrl;

  const UpdateInfo({
    required this.tagName,
    required this.buildNumber,
    required this.notes,
    required this.apkUrl,
  });
}

class UpdateService {
  static const String _latestReleaseApi =
      'https://api.github.com/repos/Shakir2007/linktovideodownloader/releases/latest';

  static Future<UpdateInfo?> fetchAvailableUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 1;

      final res = await http
          .get(
            Uri.parse(_latestReleaseApi),
            headers: {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 12));

      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (json['tag_name'] ?? '').toString();
      final match = RegExp(r'(\d+)$').firstMatch(tag);
      if (match == null) return null;

      final remoteBuild = int.tryParse(match.group(1)!) ?? 0;
      if (remoteBuild <= currentBuild) return null;

      final assets = (json['assets'] as List?) ?? const [];
      String apkUrl = '';
      for (final asset in assets) {
        if (asset is Map) {
          final name = (asset['name'] ?? '').toString().toLowerCase();
          if (name.endsWith('.apk')) {
            apkUrl = (asset['browser_download_url'] ?? '').toString();
            break;
          }
        }
      }
      if (apkUrl.isEmpty) {
        apkUrl = (json['html_url'] ?? '').toString();
      }
      if (apkUrl.isEmpty) return null;

      return UpdateInfo(
        tagName: tag,
        buildNumber: remoteBuild,
        notes: (json['body'] ?? 'New APK build is ready to install.').toString(),
        apkUrl: apkUrl,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> checkForUpdate(
    BuildContext context, {
    bool showUpToDateMessage = false,
  }) async {
    final update = await fetchAvailableUpdate();
    if (!context.mounted) return;

    if (update == null) {
      if (showUpToDateMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are already on the latest version.')),
        );
      }
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: Color(0xFF818CF8)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Update Available (${update.tagName})',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Text(
          update.notes,
          maxLines: 6,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Later'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await launchUrl(
                Uri.parse(update.apkUrl),
                mode: LaunchMode.externalApplication,
              );
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Update Now'),
          ),
        ],
      ),
    );
  }
}
