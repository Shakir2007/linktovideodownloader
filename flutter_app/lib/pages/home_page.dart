import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/video_info.dart';
import '../widgets/animated_backdrop.dart';
import 'formats_page.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onSessionUpdated;
  const HomePage({super.key, required this.onSessionUpdated});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _urlController = TextEditingController();
  String? _inlineError;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() {
        _urlController.text = data.text!.trim();
        _inlineError = null;
      });
    }
  }

  Future<void> _openAnalyzer() async {
    final raw = _urlController.text.trim();
    if (raw.isEmpty || (!raw.startsWith('http://') && !raw.startsWith('https://'))) {
      setState(() => _inlineError = 'Please enter a valid http/https video link.');
      return;
    }

    setState(() => _inlineError = null);

    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => FormatsPage(
          url: raw,
          onSessionUpdated: widget.onSessionUpdated,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final offset = Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offset, child: child),
          );
        },
      ),
    );
    widget.onSessionUpdated();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBackdrop(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF818CF8).withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, size: 15, color: Color(0xFFA5B4FC)),
                        SizedBox(width: 6),
                        Text(
                          'Ultra 4K • Real Formats Only • Zero Saved History',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFC7D2FE),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Colors.white, Color(0xFFC4B5FD)],
                  ).createShader(bounds),
                  child: const Text(
                    'Download Any Video\n& Audio Instantly',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Paste a link below to inspect every real resolution up to 4K (2160p) and audio bitrate available on the web.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.white60, height: 1.5),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827).withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _urlController,
                        onSubmitted: (_) => _openAnalyzer(),
                        style: const TextStyle(fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'https://youtube.com/... or any video link',
                          filled: true,
                          fillColor: const Color(0xFF0B1120),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.link_rounded),
                          suffixIcon: IconButton(
                            tooltip: 'Paste from clipboard',
                            icon: const Icon(Icons.content_paste_rounded),
                            onPressed: _pasteFromClipboard,
                          ),
                        ),
                      ),
                      if (_inlineError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _inlineError!,
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _openAnalyzer,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.rocket_launch_rounded),
                          label: const Text(
                            'Analyze & Show Formats',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _FeatureBadge(icon: Icons.hd_rounded, label: 'Up to 4K 2160p'),
                    _FeatureBadge(icon: Icons.audiotrack_rounded, label: 'Audio Streams'),
                    _FeatureBadge(icon: Icons.shield_outlined, label: 'Clears on Reload'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF818CF8)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      ),
    );
  }
}

Future<void> openExistingVideoPage(
  BuildContext context,
  VideoInfo info,
  VoidCallback onSessionUpdated,
) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => FormatsPage(
        url: info.webpageUrl,
        preloadedInfo: info,
        onSessionUpdated: onSessionUpdated,
      ),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  onSessionUpdated();
}
