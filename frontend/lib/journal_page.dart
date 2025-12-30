import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';
import 'services/translation_service.dart';
import 'routines_page.dart';
import 'habits_page.dart';
import 'widgets/dot_grid_background.dart';
import 'daily_log_page.dart';

class JournalPage extends StatefulWidget {
  final ApiService apiService;
  const JournalPage({super.key, required this.apiService});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Journal",
          style: GoogleFonts.kalam(fontWeight: FontWeight.bold, fontSize: 28),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).primaryColor,
          labelStyle: GoogleFonts.kalam(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          unselectedLabelColor: Colors.grey,
          unselectedLabelStyle: GoogleFonts.kalam(fontSize: 16),
          indicatorColor: Theme.of(context).primaryColor,
          tabs: [
            Tab(text: "Daily Log"),
            Tab(text: "Habits"),
            Tab(text: TranslationService.get('nav_routines') ?? "Routines"),
          ],
        ),
      ),
      body: DotGridBackground(
        child: TabBarView(
          controller: _tabController,
          children: [
            DailyLogPage(apiService: widget.apiService),
            HabitsPage(apiService: widget.apiService),
            RoutinesPage(apiService: widget.apiService),
          ],
        ),
      ),
    );
  }
}
