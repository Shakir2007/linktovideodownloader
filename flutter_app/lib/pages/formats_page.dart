import 'package:flutter/material.dart';
import '../models/video_info.dart';
import '../services/api_service.dart';
import '../services/download_helper.dart';
import '../services/session_store.dart';
import '../services/youtube_local_service.dart';
import '../widgets/analyzing_view.dart';
import '../widgets/animated_backdrop.dart';

class FormatsPage extends StatefulWidget {
  final String url;
  final VideoInfo? preloadedInfo;
  final VoidCallback onSessionUpdated;

  const FormatsPage({
    super.key,
    required this.url,
    this.preloadedInfo,
    required this.onSessionUpdated,
  });

  @override
  State<FormatsPage> createState() => _FormatsPageState();
}

class _FormatsPageState extends State<FormatsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isLoading = true;
  String? _error;
  VideoInfo? _info;
  String? _activeDownloadId;
  double? _downloadProgress;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.preloadedInfo != null) {
      _info = widget.preloadedInfo;
      _isLoading = false;
    } else {
      _loadFormats();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFormats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final info = await ApiService.fetchFormats(widget.url);
      SessionStore.recordInspected(info);
      widget.onSessionUpdated();
      if (!mounted) return;
      setState(() {
        _info = info;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleDownload({
    required String formatId,
    required String mediaType,
    required String ext,
    required String label,
    bool needsMerge = false,
    bool extractAudio = false,
  }) async {
    final info = _info;
    if (info == null) return;

    final key = '$mediaType:$formatId';
    setState(() {
      _activeDownloadId = key;
      _downloadProgress = null;
    });

    try {
      final isLocalYt = isDirectYouTubeSupported(info.webpageUrl) &&
          (formatId.startsWith('muxed:') ||
              formatId.startsWith('video:') ||
              formatId.startsWith('audio:'));

      final String result;
      if (isLocalYt) {
        result = await downloadYouTubeLocal(
          url: info.webpageUrl,
          formatId: formatId,
          suggestedFilename: '${info.title}.$ext',
          onProgress: (p) {
            if (mounted) setState(() => _downloadProgress = p);
          },
        );
      } else {
        final uri = ApiService.buildDownloadUri(
          url: info.webpageUrl,
          formatId: formatId,
          mediaType: mediaType,
          ext: ext,
          needsMerge: needsMerge,
          extractAudio: extractAudio,
        );

        result = await startDownload(
          downloadUri: uri,
          suggestedFilename: '${info.title}.$ext',
          onProgress: (p) {
            if (mounted) setState(() => _downloadProgress = p);
          },
        );
      }

      SessionStore.recordDownload(info.webpageUrl, '$label (${ext.toUpperCase()})');
      widget.onSessionUpdated();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _activeDownloadId = null;
          _downloadProgress = null;
        });
      }
    }
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) return '';
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1120),
        title: const Text('Available Formats'),
        centerTitle: false,
      ),
      body: AnimatedBackdrop(
        child: _isLoading
            ? AnalyzingView(url: widget.url)
            : _error != null
                ? _buildErrorView(_error!)
                : _buildFormatsBody(_info!),
      ),
    );
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF111827).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Color(0xFFFCA5A5)),
              const SizedBox(height: 12),
              const Text(
                'Could Not Extract Formats',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _loadFormats,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormatsBody(VideoInfo info) {
    final durationStr = _formatDuration(info.duration);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827).withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    if (info.thumbnail != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          info.thumbnail!,
                          width: 120,
                          height: 74,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 120,
                            height: 74,
                            color: Colors.black26,
                            child: const Icon(Icons.movie_outlined),
                          ),
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (info.extractor != null)
                                _Chip(label: info.extractor!),
                              if (durationStr.isNotEmpty)
                                _Chip(label: durationStr),
                              if (info.uploader != null)
                                _Chip(label: info.uploader!),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF111827).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white10),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: [
                    Tab(text: 'Video (${info.videoFormats.length})'),
                    Tab(text: 'Audio (${info.audioFormats.length})'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildVideoList(info.videoFormats),
                    _buildAudioList(info.audioFormats),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoList(List<VideoFormatItem> items) {
    if (items.isEmpty) {
      return const Center(child: Text('No video formats found.'));
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final f = items[index];
        final key = 'video:${f.formatId}';
        final isDownloading = _activeDownloadId == key;
        final parts = <String>[
          f.ext.toUpperCase(),
          if (f.fps != null) '${f.fps!.round()}fps',
          if (f.vcodec != null && f.vcodec!.isNotEmpty) f.vcodec!,
          if (f.filesizeText != null) f.filesizeText!,
          if (f.needsMerge) 'Auto Audio Merge',
        ];
        return _FormatCard(
          title: f.quality,
          subtitle: parts.join(' • '),
          icon: Icons.videocam_rounded,
          isDownloading: isDownloading,
          progress: isDownloading ? _downloadProgress : null,
          onDownload: _activeDownloadId != null
              ? null
              : () => _handleDownload(
                    formatId: f.formatId,
                    mediaType: 'video',
                    ext: f.ext,
                    label: f.quality,
                    needsMerge: f.needsMerge,
                  ),
        );
      },
    );
  }

  Widget _buildAudioList(List<AudioFormatItem> items) {
    if (items.isEmpty) {
      return const Center(child: Text('No audio formats found.'));
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final f = items[index];
        final key = 'audio:${f.formatId}';
        final isDownloading = _activeDownloadId == key;
        final parts = <String>[
          f.ext.toUpperCase(),
          if (f.acodec != null && f.acodec!.isNotEmpty) f.acodec!,
          if (f.filesizeText != null) f.filesizeText!,
        ];
        return _FormatCard(
          title: f.quality,
          subtitle: parts.join(' • '),
          icon: Icons.audiotrack_rounded,
          isDownloading: isDownloading,
          progress: isDownloading ? _downloadProgress : null,
          onDownload: _activeDownloadId != null
              ? null
              : () => _handleDownload(
                    formatId: f.formatId,
                    mediaType: 'audio',
                    ext: f.ext,
                    label: f.quality,
                    extractAudio: f.extractAudio,
                  ),
        );
      },
    );
  }
}

class _FormatCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isDownloading;
  final double? progress;
  final VoidCallback? onDownload;

  const _FormatCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isDownloading,
    required this.progress,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827).withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFFA5B4FC), size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                onPressed: onDownload,
                icon: isDownloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(isDownloading ? 'Saving' : 'Download'),
              ),
            ],
          ),
          if (isDownloading) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, color: Colors.white70),
      ),
    );
  }
}
