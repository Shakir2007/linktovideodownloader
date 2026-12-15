import '../models/video_info.dart';

bool isDirectYouTubeSupported(String url) => false;

Future<VideoInfo> fetchYouTubeFormatsLocal(String url) {
  throw UnsupportedError('Direct local extraction is only supported on Android/IO.');
}

Future<String> downloadYouTubeLocal({
  required String url,
  required String formatId,
  required String suggestedFilename,
  required void Function(double? progress) onProgress,
}) {
  throw UnsupportedError('Direct local download is only supported on Android/IO.');
}
