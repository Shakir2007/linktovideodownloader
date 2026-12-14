import 'package:url_launcher/url_launcher.dart';

Future<String> startDownload({
  required Uri downloadUri,
  required String suggestedFilename,
  required void Function(double? progress) onProgress,
}) async {
  onProgress(null);
  final launched = await launchUrl(
    downloadUri,
    mode: LaunchMode.platformDefault,
  );
  if (!launched) {
    throw Exception('Could not start browser download.');
  }
  return 'Download started in your browser';
}
