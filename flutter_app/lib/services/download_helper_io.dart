import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

Future<String> startDownload({
  required Uri downloadUri,
  required String suggestedFilename,
  required void Function(double? progress) onProgress,
}) async {
  final client = http.Client();
  try {
    final request = http.Request('GET', downloadUri);
    final response = await client.send(request);
    if (response.statusCode != 200) {
      throw Exception('Download failed (${response.statusCode})');
    }

    Directory? targetDir;
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        targetDir = publicDownloads;
      }
    }
    targetDir ??= await getApplicationDocumentsDirectory();

    final safeName = suggestedFilename.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_');
    final file = File('${targetDir.path}/$safeName');
    final sink = file.openWrite();

    final total = response.contentLength ?? 0;
    int received = 0;

    await for (final chunk in response.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (total > 0) {
        onProgress(received / total);
      } else {
        onProgress(null);
      }
    }
    await sink.close();
    return 'Saved to ${file.path}';
  } finally {
    client.close();
  }
}
