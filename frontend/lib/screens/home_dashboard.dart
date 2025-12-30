import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:confetti/confetti.dart';
import 'dart:math' as math;
import 'package:device_calendar/device_calendar.dart';
import '../services/calendar_service.dart';
import '../services/api_service.dart';
import 'conversation_page.dart';
import '../services/translation_service.dart';
import '../widgets/task_card.dart';
import '../widgets/add_task_dialog.dart';

class HomeDashboard extends StatelessWidget {
  final List<dynamic> tasks;
  final VoidCallback onRefresh;
  final ApiService apiService;
  final bool isLoading;

  const HomeDashboard({
    super.key,
    required this.tasks,
    required this.onRefresh,
    required this.apiService,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final allTasks = tasks;
    final doneCount = allTasks.where((t) => t['status'] == 'done').length;
    final progress = allTasks.isEmpty ? 0.0 : doneCount / allTasks.length;

    return _HomeDashboardStateful(
      tasks: tasks,
      onRefresh: onRefresh,
      apiService: apiService,
      isLoading: isLoading,
      progress: progress,
      doneToday: doneCount,
      totalToday: allTasks.length,
    );
  }
}

class _HomeDashboardStateful extends StatefulWidget {
  final List<dynamic> tasks;
  final VoidCallback onRefresh;
  final ApiService apiService;
  final bool isLoading;
  final double progress;
  final int doneToday;
  final int totalToday;

  const _HomeDashboardStateful({
    required this.tasks,
    required this.onRefresh,
    required this.apiService,
    required this.isLoading,
    required this.progress,
    required this.doneToday,
    required this.totalToday,
  });

  @override
  State<_HomeDashboardStateful> createState() => _HomeDashboardStatefulState();
}

class _HomeDashboardStatefulState extends State<_HomeDashboardStateful> {
  String _selectedFilter = 'All';
  late ConfettiController _confettiController;
  String? _morningBriefing;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    _initData();
  }

  Future<void> _initData() async {
    await _fetchCalendarEvents();
    if (mounted) {
      _loadMorningBriefing();
    }
  }

  final CalendarService _calendarService = CalendarService();
  List<Event> _events = [];
  bool _isLoadingEvents = true;

  Future<void> _fetchCalendarEvents() async {
    final events = await _calendarService.fetchTodayEvents();
    if (mounted) {
      setState(() {
        _events = events;
        _isLoadingEvents = false;
      });
    }
  }

  Future<void> _loadMorningBriefing() async {
    final briefing = await widget.apiService.fetchMorningBriefing(_events);
    if (mounted && briefing != null) {
      setState(() {
        _morningBriefing = briefing;
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var filteredTasks = List.from(widget.tasks);
    if (_selectedFilter == 'Active') {
      filteredTasks = filteredTasks
          .where((t) => t['status'] != 'done')
          .toList();
    } else if (_selectedFilter == 'High Priority') {
      filteredTasks = filteredTasks
          .where((t) => t['priority'] == 'high')
          .toList();
    }

    filteredTasks.sort((a, b) {
      final bool aDone = a['status'] == 'done';
      final bool bDone = b['status'] == 'done';
      if (aDone && !bDone) return 1;
      if (!aDone && bDone) return -1;
      if (a['priority'] == 'high' && b['priority'] != 'high') return -1;
      if (a['priority'] != 'high' && b['priority'] == 'high') return 1;
      return (a['due_date'] ?? "").compareTo(b['due_date'] ?? "");
    });

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    List<dynamic> overdue = [];
    List<dynamic> today = [];
    List<dynamic> upcoming = [];
    List<dynamic> doneTasks = [];

    for (var t in filteredTasks) {
      if (t['status'] == 'done') {
        doneTasks.add(t);
        continue;
      }
      if (t['due_date'] == null || t['due_date'] == "") {
        upcoming.add(t);
        continue;
      }
      DateTime due = DateTime.parse(t['due_date']);
      DateTime dueDay = DateTime(due.year, due.month, due.day);

      if (dueDay.isBefore(todayStart)) {
        overdue.add(t);
      } else if (dueDay.isAtSameMomentAs(todayStart)) {
        today.add(t);
      } else {
        upcoming.add(t);
      }
    }

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => widget.onRefresh(),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(24.0),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat(
                                    'EEEE, d MMM',
                                    TranslationService.currentLanguage.value,
                                  ).format(DateTime.now()).toUpperCase(),
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  TranslationService.get('my_tasks'),
                                  style: GoogleFonts.poppins(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ConversationPage(
                                          apiService: widget.apiService,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.greenAccent.withOpacity(
                                        0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.headset_mic,
                                      color: Colors.greenAccent,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _showAddDialog(context),
                                  icon: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.add,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).primaryColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.2),
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.person,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // CALENDAR SCHEDULE (New)
                        if (_events.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Your Schedule",
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "${_events.length} events",
                                style: GoogleFonts.inter(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 100,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _events.length,
                              itemBuilder: (context, index) {
                                final event = _events[index];
                                final start = event.start != null
                                    ? DateFormat.Hm().format(event.start!)
                                    : "All Day";
                                return Container(
                                  width: 200,
                                  margin: const EdgeInsets.only(right: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.blueAccent.withOpacity(0.2),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        start,
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blueAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        event.title ?? "Untitled",
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],

                        const SizedBox(height: 24),

                        // AI MORNING BRIEFING
                        if (_morningBriefing != null) ...[
                          Dismissible(
                            key: const Key("morning_briefing"),
                            onDismissed: (_) {
                              setState(() {
                                _morningBriefing = null;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 24),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.3),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.auto_awesome,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Morning Briefing",
                                          style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Theme.of(
                                              context,
                                            ).primaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _morningBriefing!,
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            color: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium?.color,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Colors.grey,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _morningBriefing = null;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // GAMIFICATION: Daily Progress Bar
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).primaryColor.withOpacity(0.8),
                                Theme.of(
                                  context,
                                ).colorScheme.secondary.withOpacity(0.8),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Your Progress",
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    "${(widget.progress * 100).toInt()}%",
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: widget.progress,
                                  minHeight: 8,
                                  backgroundColor: Colors.black26,
                                  valueColor: const AlwaysStoppedAnimation(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "${widget.doneToday}/${widget.totalToday} tasks completed",
                                style: GoogleFonts.inter(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // FILTERS
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _filterChip('All'),
                              const SizedBox(width: 8),
                              _filterChip('Active'),
                              const SizedBox(width: 8),
                              _filterChip('High Priority'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        if (filteredTasks.isNotEmpty) ...[
                          Text(
                            "TASKS (${filteredTasks.length})",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ]),
                    ),
                  ),

                  // Task List
                  if (widget.isLoading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (filteredTasks.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.filter_list_off,
                              size: 64,
                              color: Colors.grey.withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "No tasks found",
                              style: GoogleFonts.inter(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // Overdue Section
                    if (overdue.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "OVERDUE (${overdue.length})",
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              if (overdue.length > 2)
                                TextButton.icon(
                                  onPressed: _showSmartRescheduleDialog,
                                  icon: const Icon(
                                    Icons.auto_fix_high,
                                    size: 16,
                                  ),
                                  label: const Text("Magic Fix"),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                    textStyle: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TaskCard(
                                task: overdue[index],
                                apiService: widget.apiService,
                                onUpdate: widget.onRefresh,
                                onConfetti: () => _confettiController.play(),
                              ),
                            );
                          }, childCount: overdue.length),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],

                    // Today Section
                    if (today.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                          child: Text(
                            "TODAY (${today.length})",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TaskCard(
                                task: today[index],
                                apiService: widget.apiService,
                                onUpdate: widget.onRefresh,
                                onConfetti: () => _confettiController.play(),
                              ),
                            );
                          }, childCount: today.length),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],

                    // Upcoming Section
                    if (upcoming.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                          child: Text(
                            "UPCOMING (${upcoming.length})",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TaskCard(
                                task: upcoming[index],
                                apiService: widget.apiService,
                                onUpdate: widget.onRefresh,
                                onConfetti: () => _confettiController.play(),
                              ),
                            );
                          }, childCount: upcoming.length),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],

                    // Completed Section
                    if (doneTasks.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                          child: Text(
                            "COMPLETED (${doneTasks.length})",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TaskCard(
                                task: doneTasks[index],
                                apiService: widget.apiService,
                                onUpdate: widget.onRefresh,
                                onConfetti:
                                    null, // No confetti for un-checking?
                              ),
                            );
                          }, childCount: doneTasks.length),
                        ),
                      ),
                    ],
                  ],

                  const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
                ],
              ),
            ),
          ),

          // Confetti Overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 20,
              gravity: 0.1,
              createParticlePath: _drawStar,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.yellow,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Path _drawStar(Size size) {
    double degToRad(double deg) => deg * (math.pi / 180.0);

    const numberOfPoints = 5;
    final halfWidth = size.width / 2;
    final externalRadius = halfWidth;
    final internalRadius = halfWidth / 2.5;
    final degreesPerStep = 360 / numberOfPoints;
    final halfDegreesPerStep = degreesPerStep / 2;
    final path = Path();
    final fullAngle = 360.0;
    path.moveTo(size.width, halfWidth);

    for (double step = 0; step < fullAngle; step += degreesPerStep) {
      path.lineTo(
        halfWidth + externalRadius * math.cos(degToRad(step)),
        halfWidth + externalRadius * math.sin(degToRad(step)),
      );
      path.lineTo(
        halfWidth +
            internalRadius * math.cos(degToRad(step + halfDegreesPerStep)),
        halfWidth +
            internalRadius * math.sin(degToRad(step + halfDegreesPerStep)),
      );
    }
    path.close();
    return path;
  }

  Widget _filterChip(String label) {
    final isSelected = _selectedFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedFilter = label);
      },
      selectedColor: Theme.of(context).primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Theme.of(context).iconTheme.color,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide(color: Colors.transparent),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AddTaskDialog(
        apiService: widget.apiService,
        onRefresh: widget.onRefresh,
      ),
    );
  }

  Future<void> _showSmartRescheduleDialog() async {
    // 1. Loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    // 2. Fetch Proposals
    final data = await widget.apiService.fetchSmartRescheduleProposals();
    if (!mounted) return;
    Navigator.of(context).pop(); // Dismiss loading

    if (data == null ||
        data['proposals'] == null ||
        (data['proposals'] as List).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No smart suggestions found right now.")),
      );
      return;
    }

    // 3. Show Verification Dialog
    final proposals = List<Map<String, dynamic>>.from(data['proposals']);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.auto_fix_high, color: Colors.purple),
            SizedBox(width: 8),
            Text("Smart Reschedule"),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: proposals.length,
            itemBuilder: (ctx, i) {
              final p = proposals[i];
              return ListTile(
                leading: const Icon(Icons.calendar_month, size: 20),
                title: Text(p['title'] ?? 'Task'),
                subtitle: Text("${p['suggested_date']} • ${p['reason'] ?? ''}"),
                isThreeLine: true,
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              _applyProposals(proposals);
            },
            child: const Text("Apply Updates"),
          ),
        ],
      ),
    );
  }

  Future<void> _applyProposals(List<Map<String, dynamic>> proposals) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    for (var p in proposals) {
      // p['suggested_date'] is YYYY-MM-DD
      // updateTask due_date expects?
      // In backend: task_data['due_date'] = datetime.fromisoformat(task_update.due_date) if logic exists?
      // Wait, I didn't update the backend logic for due_date yet!
      // I added due_date to TaskUpdate model, but did I update the logic in `update_task` function?
      // Let's check backend/main.py at line 441.

      await widget.apiService.updateTask(p['id'], dueDate: p['suggested_date']);
    }

    if (mounted) {
      Navigator.pop(context); // Dismiss loading
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Magic Fix Applied! 🪄")));
      widget.onRefresh(); // Refresh task list
    }
  }
}
