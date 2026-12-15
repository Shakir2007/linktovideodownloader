import 'package:flutter/material.dart';
import 'pages/guide_page.dart';
import 'pages/history_page.dart';
import 'pages/home_page.dart';
import 'services/session_store.dart';
import 'services/update_service.dart';

void main() {
  runApp(const VideoDownloaderApp());
}

class VideoDownloaderApp extends StatelessWidget {
  const VideoDownloaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6366F1);
    return MaterialApp(
      title: 'LinkToVideoDownloader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF0F172A),
        ),
        scaffoldBackgroundColor: const Color(0xFF060913),
        cardColor: const Color(0xFF111827),
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    SessionStore.restore().then((_) => _refreshSession());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        UpdateService.checkForUpdate(context);
      }
    });
  }

  void _refreshSession() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final historyCount = SessionStore.items.length;

    final Widget currentPage = switch (_selectedIndex) {
      0 => HomePage(onSessionUpdated: _refreshSession),
      1 => HistoryPage(onSessionUpdated: _refreshSession),
      _ => const GuidePage(),
    };

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF060913),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.download_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text(
              'LinkToVideoDownloader',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Check for Updates',
            icon: const Icon(Icons.system_update_rounded, size: 20),
            onPressed: () => UpdateService.checkForUpdate(
              context,
              showUpToDateMessage: true,
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: currentPage,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0B1120),
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Downloader',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text('$historyCount'),
              child: const Icon(Icons.history_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: historyCount > 0,
              label: Text('$historyCount'),
              child: const Icon(Icons.history_rounded),
            ),
            label: 'Session',
          ),
          const NavigationDestination(
            icon: Icon(Icons.info_outline_rounded),
            selectedIcon: Icon(Icons.info_rounded),
            label: 'Guide',
          ),
        ],
      ),
    );
  }
}
