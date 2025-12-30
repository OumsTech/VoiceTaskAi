import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'services/api_service.dart';
import 'services/translation_service.dart';

import 'widgets/year_in_pixels.dart';

class HabitsPage extends StatefulWidget {
  final ApiService apiService;
  const HabitsPage({super.key, required this.apiService});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  List<dynamic> _habits = [];
  bool _isLoading = true;
  String? _selectedMood;

  @override
  void initState() {
    super.initState();
    _fetchHabits();
    _fetchMood();
  }

  Future<void> _fetchMood() async {
    final moodLog = await widget.apiService.getTodayMood();
    if (moodLog != null && mounted) {
      setState(() {
        _selectedMood = moodLog['mood'];
      });
    }
  }

  Future<void> _setMood(String mood) async {
    setState(() => _selectedMood = mood);
    await widget.apiService.setMood(mood);
  }

  Future<void> _fetchHabits() async {
    setState(() => _isLoading = true);
    final habits = await widget.apiService.fetchHabits();
    if (mounted) {
      setState(() {
        _habits = habits;
        _isLoading = false;
      });
    }
  }

  Future<void> _createHabit() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(TranslationService.get('new_habit')),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            hintText: TranslationService.get('enter_habit_name'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(TranslationService.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.isNotEmpty) {
                await widget.apiService.createHabit(ctrl.text);
                if (mounted) Navigator.pop(context);
                _fetchHabits();
              }
            },
            child: Text(TranslationService.get('create')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Handled by parent or default
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _habits.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: _habits.length + 3, // +1 header, +1 mood, +1 heatmap
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Habit Tracker",
                          style: GoogleFonts.kalam(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        IconButton(
                          onPressed: _createHabit,
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.add,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                if (index == 1) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: _buildMoodSelector(),
                  );
                }
                if (index == 2) {
                  return YearInPixels(apiService: widget.apiService);
                }
                return _buildHabitCard(_habits[index - 3]);
              },
            ),
    );
  }

  Widget _buildMoodSelector() {
    final moods = [
      {'val': 'great', 'emoji': '🤩', 'label': 'Great'},
      {'val': 'good', 'emoji': '🙂', 'label': 'Good'},
      {'val': 'okay', 'emoji': '😐', 'label': 'Okay'},
      {'val': 'tired', 'emoji': '😴', 'label': 'Tired'},
      {'val': 'bad', 'emoji': '😞', 'label': 'Bad'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "How are you feeling today?",
            style: GoogleFonts.kalam(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: moods.map((m) {
              final isSelected = _selectedMood == m['val'];
              return GestureDetector(
                onTap: () => _setMood(m['val'] as String),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Theme.of(context).primaryColor.withOpacity(0.2)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).primaryColor,
                            width: 2,
                          )
                        : null,
                  ),
                  child: Column(
                    children: [
                      Text(
                        m['emoji'] as String,
                        style: TextStyle(fontSize: 32),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.track_changes,
            size: 64,
            color: Colors.grey.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text("No habits yet", style: GoogleFonts.inter(color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _createHabit, child: Text("Start a Habit")),
        ],
      ),
    );
  }

  Widget _buildHabitCard(dynamic habit) {
    final completedDates =
        (habit['completed_dates'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toSet() ??
        {};
    final streak = habit['streak'] ?? 0;

    // Generate last 7 days including today
    final today = DateTime.now();
    final weekDates = List.generate(7, (i) {
      return today.subtract(Duration(days: 6 - i));
    });

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                habit['title'] ?? 'Habit',
                style: GoogleFonts.kalam(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department,
                    size: 18,
                    color: Colors.orangeAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "$streak",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () async {
                      await widget.apiService.deleteHabit(habit['id']);
                      _fetchHabits();
                    },
                    child: Icon(Icons.close, size: 16, color: Colors.grey[400]),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Week Bubbles
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: weekDates.map((date) {
              final dateStr = DateFormat('yyyy-MM-dd').format(date);
              final isCompleted = completedDates.contains(dateStr);
              final isToday = dateStr == DateFormat('yyyy-MM-dd').format(today);
              final dayLabel = DateFormat('E').format(date)[0]; // M, T, W

              return GestureDetector(
                onTap: () async {
                  // Optimistic Update
                  setState(() {
                    if (isCompleted) {
                      (habit['completed_dates'] as List).remove(dateStr);
                    } else {
                      (habit['completed_dates'] as List).add(dateStr);
                    }
                  });
                  // API Call
                  await widget.apiService.toggleHabit(
                    habit['id'],
                    date: dateStr,
                  );
                  _fetchHabits(); // Refresh for correct streak calc
                },
                child: Column(
                  children: [
                    Text(
                      dayLabel,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: Colors.grey,
                        fontWeight: isToday
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? Theme.of(context).primaryColor
                            : Theme.of(context).scaffoldBackgroundColor,
                        shape: BoxShape.circle,
                        border: isToday && !isCompleted
                            ? Border.all(
                                color: Theme.of(context).primaryColor,
                                width: 2,
                              )
                            : null,
                      ),
                      child: isCompleted
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
