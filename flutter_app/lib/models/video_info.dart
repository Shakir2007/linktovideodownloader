class VideoFormatItem {
  final String formatId;
  final String quality;
  final int height;
  final num? fps;
  final String ext;
  final bool hasAudio;
  final bool needsMerge;
  final String? filesizeText;
  final String? vcodec;

  VideoFormatItem({
    required this.formatId,
    required this.quality,
    required this.height,
    required this.fps,
    required this.ext,
    required this.hasAudio,
    required this.needsMerge,
    required this.filesizeText,
    required this.vcodec,
  });

  factory VideoFormatItem.fromJson(Map<String, dynamic> json) {
    return VideoFormatItem(
      formatId: json['format_id']?.toString() ?? '',
      quality: json['quality']?.toString() ?? 'Unknown',
      height: (json['height'] as num?)?.toInt() ?? 0,
      fps: json['fps'] as num?,
      ext: json['ext']?.toString() ?? 'mp4',
      hasAudio: json['has_audio'] == true,
      needsMerge: json['needs_merge'] == true,
      filesizeText: json['filesize_text']?.toString(),
      vcodec: json['vcodec']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'format_id': formatId,
        'quality': quality,
        'height': height,
        'fps': fps,
        'ext': ext,
        'has_audio': hasAudio,
        'needs_merge': needsMerge,
        'filesize_text': filesizeText,
        'vcodec': vcodec,
      };
}

class AudioFormatItem {
  final String formatId;
  final String quality;
  final int abr;
  final String ext;
  final String? filesizeText;
  final String? acodec;
  final bool extractAudio;

  AudioFormatItem({
    required this.formatId,
    required this.quality,
    required this.abr,
    required this.ext,
    required this.filesizeText,
    required this.acodec,
    required this.extractAudio,
  });

  factory AudioFormatItem.fromJson(Map<String, dynamic> json) {
    return AudioFormatItem(
      formatId: json['format_id']?.toString() ?? '',
      quality: json['quality']?.toString() ?? 'Audio',
      abr: (json['abr'] as num?)?.toInt() ?? 0,
      ext: json['ext']?.toString() ?? 'm4a',
      filesizeText: json['filesize_text']?.toString(),
      acodec: json['acodec']?.toString(),
      extractAudio: json['extract_audio'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'format_id': formatId,
        'quality': quality,
        'abr': abr,
        'ext': ext,
        'filesize_text': filesizeText,
        'acodec': acodec,
        'extract_audio': extractAudio,
      };
}

class VideoInfo {
  final String title;
  final String? thumbnail;
  final int? duration;
  final String? uploader;
  final String? extractor;
  final String webpageUrl;
  final List<VideoFormatItem> videoFormats;
  final List<AudioFormatItem> audioFormats;

  VideoInfo({
    required this.title,
    required this.thumbnail,
    required this.duration,
    required this.uploader,
    required this.extractor,
    required this.webpageUrl,
    required this.videoFormats,
    required this.audioFormats,
  });

  factory VideoInfo.fromJson(Map<String, dynamic> json) {
    final videos = (json['video_formats'] as List<dynamic>? ?? [])
        .map((e) => VideoFormatItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final audios = (json['audio_formats'] as List<dynamic>? ?? [])
        .map((e) => AudioFormatItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return VideoInfo(
      title: json['title']?.toString() ?? 'Untitled Video',
      thumbnail: json['thumbnail']?.toString(),
      duration: (json['duration'] as num?)?.toInt(),
      uploader: json['uploader']?.toString(),
      extractor: json['extractor']?.toString(),
      webpageUrl: json['webpage_url']?.toString() ?? '',
      videoFormats: videos,
      audioFormats: audios,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'thumbnail': thumbnail,
        'duration': duration,
        'uploader': uploader,
        'extractor': extractor,
        'webpage_url': webpageUrl,
        'video_formats': videoFormats.map((e) => e.toJson()).toList(),
        'audio_formats': audioFormats.map((e) => e.toJson()).toList(),
      };
}
