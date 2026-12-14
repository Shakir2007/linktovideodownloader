import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/session_store.dart';
import '../widgets/animated_backdrop.dart';
import 'home_page.dart';

class HistoryPage extends StatelessWidget {
  final VoidCallback onSessionUpdated;
  const HistoryPage({super.key, required this.onSessionUpdated});

  @override
  Widget build(BuildContext context) {
    final items = SessionStore.items;
    return AnimatedBackdrop(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Session History',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            kIsWeb
                                ? 'Temporary in-memory list • Automatically clears on page reload'
                                : 'Saved in phone recovery file • Survives app restart',
                            style: const TextStyle(fontSize: 12, color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                    if (items.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () {
                          SessionStore.clear();
                          onSessionUpdated();
                        },
                        icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                        label: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history_toggle_off_rounded,
                                  size: 56, color: Colors.white24),
                              SizedBox(height: 12),
                              Text(
                                'No items in this session yet',
                                style: TextStyle(color: Colors.white60, fontSize: 15),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Links you analyze before reloading appear here for quick re-download.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white38, fontSize: 12),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final info = item.info;
                            return InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => openExistingVideoPage(
                                context,
                                info,
                                onSessionUpdated,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF111827).withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: Row(
                                  children: [
                                    if (info.thumbnail != null)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          info.thumbnail!,
                                          width: 96,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            width: 96,
                                            height: 60,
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
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item.downloadedLabels.isEmpty
                                                ? 'Tap to open formats & download'
                                                : 'Downloaded: ${item.downloadedLabels.join(', ')}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFFA5B4FC),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 16,
                                      color: Colors.white54,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
