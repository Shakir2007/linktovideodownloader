import '../models/video_info.dart';
import 'youtube_local_service.dart';

class ApiService {
  static Future<VideoInfo> fetchFormats(String url) async {
    final trimmed = url.trim();
    if (isDirectYouTubeSupported(trimmed)) {
      return fetchYouTubeFormatsLocal(trimmed);
    }

    throw Exception(
      'Serverless APK mode: only YouTube links are supported on-device without a backend server.',
    );
  }

  static Uri buildDownloadUri({
    required String url,
    required String formatId,
    required String mediaType,
    required String ext,
    bool needsMerge = false,
    bool extractAudio = false,
  }) {
    throw UnsupportedError(
      'Direct on-device download is used in APK-only mode.',
    );
  }
}
