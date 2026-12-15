import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/video_info.dart';
import 'youtube_local_service.dart';

class ApiService {
  // Routed via Cloudflare Worker so Web & APK share the exact same endpoint
  // without CORS issues or rebuilding the APK if the backend host changes.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://linktovideodownloader.quantamnetpro.com',
  );

  static Future<VideoInfo> fetchFormats(String url) async {
    final trimmed = url.trim();
    // On Android APK, extract YouTube directly using the user's phone IP
    // (zero cookies, zero backend server required).
    if (isDirectYouTubeSupported(trimmed)) {
      return fetchYouTubeFormatsLocal(trimmed);
    }

    final uri = Uri.parse('$baseUrl/api/formats');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'url': trimmed}),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      String message = 'Failed to fetch formats (${response.statusCode})';
      try {
        final err = jsonDecode(response.body);
        if (err is Map && err['detail'] != null) {
          message = err['detail'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return VideoInfo.fromJson(data);
  }

  static Uri buildDownloadUri({
    required String url,
    required String formatId,
    required String mediaType,
    required String ext,
    bool needsMerge = false,
    bool extractAudio = false,
  }) {
    return Uri.parse('$baseUrl/api/download').replace(
      queryParameters: {
        'url': url,
        'format_id': formatId,
        'media_type': mediaType,
        'ext': ext,
        'needs_merge': needsMerge.toString(),
        'extract_audio': extractAudio.toString(),
      },
    );
  }
}
