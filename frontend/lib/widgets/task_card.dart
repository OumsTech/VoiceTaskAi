import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../task_detail_page.dart'; // Assuming this is in lib/
import '../services/translation_service.dart'; // Though not used explicitly in snippet, good practice?
// Actually checking code, it uses TranslationService? No
// It uses Theme, Colors, Icons, DateFormat.

class TaskCard extends StatelessWidget {
  final dynamic task;
  final ApiService apiService;
  final VoidCallback onUpdate;
  final VoidCallback? onConfetti;

  const TaskCard({
    super.key,
    required this.task,
    required this.apiService,
    required this.onUpdate,
    this.onConfetti,
  });

  @override
  Widget build(BuildContext context) {
    final priority = task['priority'] ?? 'medium';
    Color priorityColor = Colors.grey;
    if (priority == 'high') priorityColor = Colors.redAccent;
    if (priority == 'medium') priorityColor = Colors.orangeAccent;

    final heroTag = task['id'] ?? 'task_${task.hashCode}';

    return InkWell(
      onTap: () async {
        final res = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TaskDetailPage(task: task, apiService: apiService),
          ),
        );
        if (res == true) onUpdate();
      },
      borderRadius: BorderRadius.circular(16),
      child: Hero(
        tag: heroTag,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white10
                    : Colors.grey.shade100,
              ),
              boxShadow: [
                if (Theme.of(context).brightness == Brightness.light)
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Checkbox Area
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: InkWell(
                    onTap: () async {
                      if (task['status'] != 'done') {
                        onConfetti?.call();
                      }
                      await apiService.updateTask(task['id'], status: 'done');
                      onUpdate();
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: priorityColor, width: 2),
                      ),
                      child: task['status'] == 'done'
                          ? Icon(Icons.check, size: 16, color: priorityColor)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task['title'] ?? "Untitled",
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          decoration: task['status'] == 'done'
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (task['description'] != null &&
                          task['description'].toString().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          task['description'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.grey,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),

                      // Meta Tags
                      Row(
                        children: [
                          if (task['due_date'] != null) ...[
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat(
                                'MMM d',
                              ).format(DateTime.parse(task['due_date'])),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: Colors.grey[500],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          // Category Tag
                          if (task['category'] != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                task['category'].toString().toUpperCase(),
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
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
