import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/translation_service.dart';

class RoutinesPage extends StatefulWidget {
  final ApiService apiService;
  const RoutinesPage({super.key, required this.apiService});

  @override
  State<RoutinesPage> createState() => _RoutinesPageState();
}

class _RoutinesPageState extends State<RoutinesPage> {
  List<dynamic> _routines = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRoutines();
  }

  Future<void> _fetchRoutines() async {
    setState(() => _isLoading = true);
    final routines = await widget.apiService.fetchRoutines();
    setState(() {
      _routines = routines;
      _isLoading = false;
    });
  }

  // ... (Keep existing _addRoutine, _editRoutine logic but trigger rebuilds) ...
  // To save space i will reimplement them cleaner below.

  Future<void> _addRoutine() async {
    final titleCtrl = TextEditingController();
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(TranslationService.get('new_routine')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: TranslationService.get('routine_name'),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text("${TranslationService.get('reminder')}: "),
                    TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (t != null) setState(() => selectedTime = t);
                      },
                      child: Text(
                        selectedTime.format(context),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(TranslationService.get('cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.isNotEmpty) {
                    final timeStr =
                        "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}";
                    final newRoutine = await widget.apiService.createRoutine(
                      titleCtrl.text,
                      timeStr,
                    );
                    if (newRoutine != null) {
                      try {
                        final rId = newRoutine['id'].hashCode;
                        await NotificationService().scheduleDailyNotification(
                          rId,
                          "Time for ${titleCtrl.text}!",
                          "Don't forget your routine.",
                          selectedTime.hour,
                          selectedTime.minute,
                        );
                      } catch (e) {
                        // ignore
                      }
                    }
                    if (context.mounted) Navigator.pop(context);
                    _fetchRoutines();
                  }
                },
                child: Text(TranslationService.get('create')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editRoutine(dynamic routine) async {
    final titleCtrl = TextEditingController(text: routine['title']);
    final parts = (routine['reminder_time'] as String).split(':');
    TimeOfDay selectedTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(TranslationService.get('edit')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: "Name"),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text("Reminder: "),
                    TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (t != null) setState(() => selectedTime = t);
                      },
                      child: Text(selectedTime.format(context)),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(TranslationService.get('cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  routine['title'] = titleCtrl.text;
                  routine['reminder_time'] =
                      "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}";
                  await widget.apiService.updateRoutineObj(routine);
                  if (context.mounted) {
                    Navigator.pop(context);
                    _fetchRoutines();
                  }
                },
                child: const Text("Save"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: Theme.of(context).brightness == Brightness.dark
                ? [const Color(0xFF141416), const Color(0xFF0F0F10)]
                : [Colors.white, const Color(0xFFF5F5F7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Premium Header
              SliverAppBar(
                floating: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
                expandedHeight: 80,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.only(left: 24, bottom: 16),
                  title: Text(
                    TranslationService.get('routine_page_title'),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: _addRoutine,
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              ),

              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_routines.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_fix_high,
                          size: 80,
                          color: Colors.grey.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No Current Routines",
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _addRoutine,
                          child: Text(TranslationService.get('create')),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    return _buildPremiumRoutineCard(_routines[index]);
                  }, childCount: _routines.length),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumRoutineCard(dynamic routine) {
    final steps = (routine['steps'] as List<dynamic>?) ?? [];
    final completedSteps = steps.where((s) => s['is_completed'] == true).length;
    final totalSteps = steps.length;
    final progress = totalSteps == 0 ? 0.0 : completedSteps / totalSteps;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header of Card
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Icon Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.wb_sunny_rounded,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(width: 16),
                // Title & Time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine['title'],
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.alarm, size: 14, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(
                            routine['reminder_time'] ?? "--:--",
                            style: GoogleFonts.inter(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Menu
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  onSelected: (value) async {
                    if (value == 'delete') {
                      await widget.apiService.deleteRoutine(routine['id']);
                      _fetchRoutines();
                    } else if (value == 'edit') {
                      _editRoutine(routine); // Helper method
                    }
                  },
                  itemBuilder: (BuildContext context) {
                    return [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(TranslationService.get('edit')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          TranslationService.get('delete'),
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ];
                  },
                ),
              ],
            ),
          ),

          // Progress Bar
          if (steps.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation(
                    progress == 1.0
                        ? Colors.greenAccent
                        : Theme.of(context).primaryColor,
                  ),
                  minHeight: 6,
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Steps
          if (steps.isNotEmpty)
            ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: steps.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: Colors.white10,
              ),
              itemBuilder: (ctx, idx) {
                final step = steps[idx];
                return CheckboxListTile(
                  activeColor: Theme.of(context).primaryColor,
                  title: Text(
                    step['title'],
                    style: GoogleFonts.inter(
                      decoration: step['is_completed']
                          ? TextDecoration.lineThrough
                          : null,
                      color: step['is_completed']
                          ? Colors.grey
                          : Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                  value: step['is_completed'],
                  onChanged: (val) async {
                    setState(() {
                      step['is_completed'] = val;
                    });
                    await widget.apiService.updateRoutineObj(routine);
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                );
              },
            ),

          // Footer Actions
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => _addStep(routine),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(TranslationService.get('add_step')),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: Colors.orangeAccent,
                  ),
                  tooltip: "Reset",
                  onPressed: () async {
                    for (var s in steps) s['is_completed'] = false;
                    setState(() {});
                    await widget.apiService.updateRoutineObj(routine);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addStep(dynamic routine) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(TranslationService.get('add_step')),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: "e.g. Read 10 pages"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(TranslationService.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.isNotEmpty) {
                final steps = (routine['steps'] as List<dynamic>);
                steps.add({'title': ctrl.text, 'is_completed': false});
                setState(() {});
                await widget.apiService.updateRoutineObj(routine);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }
}
