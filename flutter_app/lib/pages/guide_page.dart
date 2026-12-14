import 'package:flutter/material.dart';
import '../widgets/animated_backdrop.dart';

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBackdrop(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Features & Privacy',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                _GuideCard(
                  icon: Icons.visibility_off_rounded,
                  title: 'Zero Persistent History',
                  body:
                      'Your inspected links and downloads are kept strictly in temporary memory for your current session only. Reloading the page or closing the app wipes everything automatically.',
                ),
                SizedBox(height: 12),
                _GuideCard(
                  icon: Icons.hd_rounded,
                  title: 'Real Formats Only (Up to 4K)',
                  body:
                      'We inspect the live source URL and display only the actual video (up to 2160p 4K) and audio formats that exist on the internet—never fake or upscaled resolutions.',
                ),
                SizedBox(height: 12),
                _GuideCard(
                  icon: Icons.layers_rounded,
                  title: 'Automatic High-Res Audio Merge',
                  body:
                      'High-resolution streams (1080p, 1440p, 4K) are automatically merged with the best available audio track using FFmpeg remuxing without quality loss.',
                ),
                SizedBox(height: 12),
                _GuideCard(
                  icon: Icons.devices_rounded,
                  title: 'Identical Web & Native Android Experience',
                  body:
                      'Built from a single Flutter codebase for both linktovideodownloader.quantamnetpro.com and the native Android APK—zero WebView wrappers.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _GuideCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF111827).withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 6),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
