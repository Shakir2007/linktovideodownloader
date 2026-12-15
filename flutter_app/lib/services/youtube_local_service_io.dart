import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/video_info.dart';

bool isDirectYouTubeSupported(String url) {
  final lower = url.toLowerCase();
  return lower.contains('youtube.com/') || lower.contains('youtu.be/');
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '';
  double val = bytes.toDouble();
  for (final unit in ['B', 'KB', 'MB', 'GB']) {
    if (val < 1024 || unit == 'GB') {
      return '${val.toStringAsFixed(1)} $unit';
    }
    val /= 1024;
  }
  return '';
}

String _qualityLabel(int height) {
  if (height >= 2160) return '4K (2160p)';
  if (height >= 1440) return '2K (1440p)';
  return '${height}p';
}

Future<VideoInfo> fetchYouTubeFormatsLocal(String url) async {
  final yt = YoutubeExplode();
  try {
    final video = await yt.videos.get(url);
    final manifest = await yt.videos.streamsClient.getManifest(video.id);

    final videoFormats = <VideoFormatItem>[];

    // 1. Combined video+audio streams (direct play, no ffmpeg needed)
    for (final s in manifest.muxed.sortByVideoQuality()) {
      final h = s.videoResolution.height;
      if (h > 2160) continue;
      final sizeBytes = s.size.totalBytes;
      videoFormats.add(
        VideoFormatItem(
          formatId: 'muxed:${s.tag}',
          quality: _qualityLabel(h),
          height: h,
          fps: s.framerate.framesPerSecond,
          ext: s.container.name,
          hasAudio: true,
          needsMerge: false,
          filesizeText: sizeBytes > 0 ? _formatBytes(sizeBytes) : null,
          vcodec: 'Video+Audio',
        ),
      );
    }

    // 2. High-res video-only streams (up to 4K) deduplicated by (height, ext)
    final seenVideo = <String>{
      for (final f in videoFormats) '${f.height}:${f.ext}',
    };
    final videoOnlySorted = manifest.videoOnly.toList()
      ..sort((a, b) => b.videoResolution.height.compareTo(a.videoResolution.height));
    for (final s in videoOnlySorted) {
      final h = s.videoResolution.height;
      if (h > 2160) continue;
      final ext = s.container.name;
      final key = '$h:$ext';
      if (seenVideo.contains(key)) continue;
      seenVideo.add(key);
      final sizeBytes = s.size.totalBytes;
      videoFormats.add(
        VideoFormatItem(
          formatId: 'video:${s.tag}',
          quality: _qualityLabel(h),
          height: h,
          fps: s.framerate.framesPerSecond,
          ext: ext,
          hasAudio: false,
          needsMerge: false,
          filesizeText: sizeBytes > 0 ? _formatBytes(sizeBytes) : null,
          vcodec: 'Video Only',
        ),
      );
    }

    videoFormats.sort((a, b) {
      final byH = b.height.compareTo(a.height);
      if (byH != 0) return byH;
      if (a.hasAudio != b.hasAudio) return a.hasAudio ? -1 : 1;
      return a.ext.compareTo(b.ext);
    });

    // 3. Real audio-only streams
    final audioSorted = manifest.audioOnly.toList()
      ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
    final seenAudio = <String>{};
    final audioFormats = <AudioFormatItem>[];
    for (final s in audioSorted) {
      final kbps = (s.bitrate.kiloBitsPerSecond).round();
      final ext = s.container.name;
      final key = '$kbps:$ext';
      if (seenAudio.contains(key)) continue;
      seenAudio.add(key);
      final sizeBytes = s.size.totalBytes;
      audioFormats.add(
        AudioFormatItem(
          formatId: 'audio:${s.tag}',
          quality: '$kbps kbps',
          abr: kbps,
          ext: ext,
          filesizeText: sizeBytes > 0 ? _formatBytes(sizeBytes) : null,
          acodec: s.audioCodec.split('.').first,
          extractAudio: false,
        ),
      );
    }

    return VideoInfo(
      title: video.title,
      thumbnail: video.thumbnails.highResUrl,
      duration: video.duration?.inSeconds,
      uploader: video.author,
      extractor: 'YouTube (Direct Device)',
      webpageUrl: video.url,
      videoFormats: videoFormats,
      audioFormats: audioFormats,
    );
  } finally {
    yt.close();
  }
}

Future<String> downloadYouTubeLocal({
  required String url,
  required String formatId,
  required String suggestedFilename,
  required void Function(double? progress) onProgress,
}) async {
  final yt = YoutubeExplode();
  try {
    final parts = formatId.split(':');
    final kind = parts.first;
    final tag = int.tryParse(parts.length > 1 ? parts[1] : '');
    if (tag == null) throw Exception('Invalid stream format ID.');

    final video = await yt.videos.get(url);
    final manifest = await yt.videos.streamsClient.getManifest(video.id);

    StreamInfo? streamInfo;
    if (kind == 'muxed') {
      streamInfo = manifest.muxed.firstWhere((s) => s.tag == tag);
    } else if (kind == 'video') {
      streamInfo = manifest.videoOnly.firstWhere((s) => s.tag == tag);
    } else {
      streamInfo = manifest.audioOnly.firstWhere((s) => s.tag == tag);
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

    final stream = yt.videos.streamsClient.get(streamInfo);
    final total = streamInfo.size.totalBytes;
    int received = 0;

    await for (final chunk in stream) {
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
    yt.close();
  }
}
