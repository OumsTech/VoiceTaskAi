import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'services/translation_service.dart';
import 'services/api_service.dart';

class HistoryPage extends StatefulWidget {
  final List<dynamic> allTasks;
  final ApiService apiService;
  final VoidCallback onRefresh;

  const HistoryPage({
    super.key,
    required this.allTasks,
    required this.apiService,
    required this.onRefresh,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _searchQuery = "";
  final TextEditingController _searchCtrl = TextEditingController();

  // We keep a local list of deleted IDs to handle "Undo" visually before committing
  final List<String> _temporarilyDeletedIds = [];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Filter: Completed + Search Query + Not Temporarily Deleted
    final completedTasks = widget.allTasks.where((task) {
      final isDone = task['status'] == 'done';
      final matchesSearch = (task['title'] ?? '')
          .toString()
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());
      final isDeleted = _temporarilyDeletedIds.contains(task['id']);
      return isDone && matchesSearch && !isDeleted;
    }).toList();

    // 2. Sort: Descending Date
    completedTasks.sort((a, b) {
      final dateA = a['created_at'] != null
          ? DateTime.parse(a['created_at'])
          : DateTime.now();
      final dateB = b['created_at'] != null
          ? DateTime.parse(b['created_at'])
          : DateTime.now();
      return dateB.compareTo(dateA);
    });

    // 3. Group by Date
    final Map<String, List<dynamic>> groupedTasks = {};
    for (var task in completedTasks) {
      final rawDate = task['created_at'];
      if (rawDate == null) continue;
      final date = DateTime.parse(rawDate);
      final label = _getDateLabel(date);
      if (!groupedTasks.containsKey(label)) {
        groupedTasks[label] = [];
      }
      groupedTasks[label]!.add(task);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          TranslationService.get('history_title'),
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: TranslationService.get('search_hint'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardTheme.color,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
        ),
      ),
      body: completedTasks.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _searchQuery.isEmpty
                        ? Icons.history_edu_rounded
                        : Icons.search_off_rounded,
                    size: 80,
                    color: Colors.grey.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isEmpty
                        ? TranslationService.get('no_history')
                        : "No results found.",
                    style: GoogleFonts.inter(color: Colors.grey, fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: groupedTasks.length,
              itemBuilder: (context, index) {
                final label = groupedTasks.keys.elementAt(index);
                final tasksForDay = groupedTasks[label]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 8,
                        bottom: 8,
                        top: 16,
                      ),
                      child: Text(
                        label.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    ...tasksForDay.map(
                      (task) => _buildAnimatedHistoryItem(task),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildAnimatedHistoryItem(dynamic task) {
    // Dismissible for Swipe-to-Delete
    return Dismissible(
      key: Key(task['id']),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      onDismissed: (direction) {
        _deleteTask(task['id']);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.green,
              size: 20,
            ),
          ),
          title: Text(
            task['title'] ?? 'Untitled',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 16,
              decoration: TextDecoration.lineThrough, // Optional
              decorationColor: Colors.grey.withOpacity(0.5),
              color: Theme.of(
                context,
              ).textTheme.bodyMedium?.color?.withOpacity(0.6),
            ),
          ),
          subtitle: task['category'] != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: Colors.grey.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          task['category'].toString().toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : null,
        ),
      ),
    );
  }

  void _deleteTask(String taskId) {
    // 1. Optimistic Update
    setState(() {
      _temporarilyDeletedIds.add(taskId);
    });

    // 2. Show SnackBar with Undo
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(
          SnackBar(
            content: Text(TranslationService.get('deleted_success')),
            action: SnackBarAction(
              label: TranslationService.get('undo'),
              textColor: Colors.yellowAccent,
              onPressed: () {
                // Undo!
                setState(() {
                  _temporarilyDeletedIds.remove(taskId);
                });
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        )
        .closed
        .then((reason) {
          // 3. If NOT undone, Commit to API
          // Note: If user pressed Undo, `_temporarilyDeletedIds` won't contain it anymore
          // But we need to be careful. The safe way is:
          // If the ID is STILL in the deleted list after the snackbar closes, then we delete it for real.
          if (_temporarilyDeletedIds.contains(taskId)) {
            widget.apiService.deleteTask(taskId).then((success) {
              if (success) {
                // Remove from _temporarilyDeletedIds to keep it clean (and trigger refresh if needed)
                if (mounted) {
                  setState(() {
                    _temporarilyDeletedIds.remove(taskId);
                  });
                  widget.onRefresh(); // Real refresh to remove from parent list
                }
              } else {
                // Failed? Put it back.
                if (mounted) {
                  setState(() => _temporarilyDeletedIds.remove(taskId));
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("Delete failed")));
                }
              }
            });
          }
        });
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final checkDate = DateTime(date.year, date.month, date.day);

    if (checkDate == today) return TranslationService.get('today');
    if (checkDate == yesterday) return TranslationService.get('yesterday');
    return DateFormat.yMMMd(
      TranslationService.currentLanguage.value,
    ).format(date);
  }
}
