import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/api_service.dart';
import 'history_page.dart';
import 'settings_page.dart';
import 'wishlist_page.dart';
import 'journal_page.dart';
import 'services/notification_service.dart';
import 'screens/login_page.dart';
import 'screens/home_dashboard.dart';
import 'app.dart';

import 'services/translation_service.dart';
import 'services/theme_service.dart'; // Import service
import 'dart:math' as math;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  await TranslationService.loadLanguage();
  runApp(const VoiceTaskApp());
}

// --- Main App Shell ---
class MainScreen extends StatefulWidget {
  final ApiService apiService;
  final ThemeService themeService;

  const MainScreen({
    super.key,
    required this.apiService,
    required this.themeService,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  List<dynamic> _tasks = [];
  bool _isLoading = true;
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    _refreshTasks();
    NotificationService().requestPermissions();
  }

  Future<void> _refreshTasks() async {
    setState(() => _isLoading = true);
    final tasks = await widget.apiService.fetchTasks();

    // Check if token was invalidated (401 handled in service)
    if (widget.apiService.token == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LoginPage(
              apiService: widget.apiService,
              themeService: widget.themeService,
            ),
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      setState(() => _isRecording = false);
      if (path != null) {
        _showLoading("Analysing audio...");
        bool success = await widget.apiService.uploadAudio(path);
        if (success) {
          _refreshTasks();
        } else {
          _showError("Could not process audio");
        }
      }
    } else {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(), path: path);
        setState(() => _isRecording = true);
      }
    }
  }

  void _showLoading(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 16),
            Text(msg),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF333333),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeDashboard(
            // FILTER: Exclude wishlist items from main dashboard
            tasks: _tasks
                .where(
                  (t) =>
                      (t['category'] ?? '').toString().toLowerCase() !=
                      'wishlist',
                )
                .toList(),
            onRefresh: _refreshTasks,
            apiService: widget.apiService,
            isLoading: _isLoading,
          ),
          JournalPage(
            apiService: widget.apiService,
          ), // JOURNAL PAGE containing Habits & Routines
          WishlistPage(
            allTasks: _tasks,
            apiService: widget.apiService,
            onRefresh: _refreshTasks,
          ),
          HistoryPage(
            allTasks: _tasks,
            apiService: widget.apiService,
            onRefresh: _refreshTasks,
          ),
          SettingsPage(
            apiService: widget.apiService,
            themeService: widget.themeService, // Pass Service
            allTasks: _tasks,
            onLogout: () async {
              await widget.apiService.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LoginPage(
                      apiService: widget.apiService,
                      themeService: widget.themeService,
                    ),
                  ),
                  (r) => false,
                );
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() => _currentIndex = idx);
          if (idx != 1) _refreshTasks(); // Refresh if not journal
        },
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        indicatorColor: Theme.of(context).primaryColor.withOpacity(0.2),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: TranslationService.get('nav_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.book_outlined),
            selectedIcon: const Icon(Icons.book),
            label: TranslationService.get('nav_journal') ?? 'Journal',
          ),
          NavigationDestination(
            icon: const Icon(Icons.star_outline),
            selectedIcon: const Icon(Icons.star),
            label: 'Wishlist',
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history),
            label: TranslationService.get('nav_history'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: TranslationService.get('nav_settings'),
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _toggleRecording,
              backgroundColor: _isRecording
                  ? Colors.red
                  : Theme.of(context).primaryColor,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ), // Squircle FAB
              child: Icon(
                _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 28,
                color: Colors.white,
              ),
            )
          : null,
    );
  }
}
