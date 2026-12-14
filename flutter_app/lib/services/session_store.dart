import '../models/video_info.dart';
import 'session_recovery.dart';

class SessionHistoryItem {
  final VideoInfo info;
  final DateTime fetchedAt;
  final List<String> downloadedLabels;

  SessionHistoryItem({
    required this.info,
    required this.fetchedAt,
    List<String>? downloadedLabels,
  }) : downloadedLabels = downloadedLabels ?? [];

  Map<String, dynamic> toJson() => {
        'info': info.toJson(),
        'fetched_at': fetchedAt.toIso8601String(),
        'downloaded_labels': downloadedLabels,
      };

  factory SessionHistoryItem.fromJson(Map<String, dynamic> json) {
    return SessionHistoryItem(
      info: VideoInfo.fromJson(json['info'] as Map<String, dynamic>),
      fetchedAt: DateTime.tryParse(json['fetched_at']?.toString() ?? '') ??
          DateTime.now(),
      downloadedLabels: (json['downloaded_labels'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

/// Web: strictly in-memory (wipes on page reload).
/// Mobile APK: saves history & links (not processing data) to a recovery file
/// in the phone's default app storage so it survives app restarts.
class SessionStore {
  static final List<SessionHistoryItem> _items = [];

  static List<SessionHistoryItem> get items => List.unmodifiable(_items);

  static Future<void> restore() async {
    final rawList = await loadRecoveryItems();
    if (rawList.isEmpty) return;
    _items
      ..clear()
      ..addAll(rawList.map(SessionHistoryItem.fromJson));
  }

  static void _persist() {
    saveRecoveryItems(_items.map((e) => e.toJson()).toList());
  }

  static void recordInspected(VideoInfo info) {
    final existingIdx =
        _items.indexWhere((item) => item.info.webpageUrl == info.webpageUrl);
    if (existingIdx != -1) {
      final existing = _items.removeAt(existingIdx);
      _items.insert(
        0,
        SessionHistoryItem(
          info: info,
          fetchedAt: DateTime.now(),
          downloadedLabels: existing.downloadedLabels,
        ),
      );
    } else {
      _items.insert(
        0,
        SessionHistoryItem(info: info, fetchedAt: DateTime.now()),
      );
    }
    _persist();
  }

  static void recordDownload(String webpageUrl, String label) {
    final idx = _items.indexWhere((item) => item.info.webpageUrl == webpageUrl);
    if (idx != -1 && !_items[idx].downloadedLabels.contains(label)) {
      _items[idx].downloadedLabels.add(label);
      _persist();
    }
  }

  static void clear() {
    _items.clear();
    clearRecoveryItems();
  }
}
