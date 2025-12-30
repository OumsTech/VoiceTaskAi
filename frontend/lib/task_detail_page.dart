import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'services/translation_service.dart';

import 'package:confetti/confetti.dart';
import 'dart:math' as math;
import 'screens/focus_mode_page.dart';

class TaskDetailPage extends StatefulWidget {
  final Map<String, dynamic> task;
  final ApiService apiService;

  const TaskDetailPage({
    super.key,
    required this.task,
    required this.apiService,
  });

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late ConfettiController _confettiController;
  bool _isEditing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task['title']);
    _descriptionController = TextEditingController(
      text: widget.task['description'] ?? '',
    );
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isLoading = true);

    final success = await widget.apiService.updateTask(
      widget.task['id'],
      title: _titleController.text,
      description: _descriptionController.text,
    );

    setState(() => _isLoading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task updated successfully!')),
      );
      Navigator.pop(context, true);
    } else if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to update task')));
    }
  }

  Future<void> _markAsDone() async {
    // 1. Play Confetti
    _confettiController.play();

    setState(() => _isLoading = true);
    final success = await widget.apiService.updateTask(
      widget.task['id'],
      status: 'done',
    );
    setState(() => _isLoading = false);

    // 2. Wait for confetti to be enjoyed before popping
    if (success && mounted) {
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context, true);
    }
  }

  Future<void> _deleteTask() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(TranslationService.get('delete_confirm_title')),
        content: Text(TranslationService.get('delete_confirm_msg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(TranslationService.get('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              TranslationService.get('delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    final success = await widget.apiService.deleteTask(widget.task['id']);
    setState(() => _isLoading = false);

    if (success && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // HERO TAG matching main.dart
    final heroTag = widget.task['id'] ?? 'task_${widget.task.hashCode}';

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(TranslationService.get('task_details')),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              // Juicy 'Mark as Done' Button
              _JuicyActionButton(
                icon: Icons.check_circle_outline,
                tooltip: TranslationService.get('mark_as_done'),
                onPressed: _isLoading ? null : _markAsDone,
                color: Colors.greenAccent,
              ),
              IconButton(
                icon: const Icon(Icons.timer, color: Colors.purpleAccent),
                tooltip: "Focus Mode",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FocusModePage(task: widget.task),
                    ),
                  );
                },
              ),
              if (!_isEditing)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: _isLoading ? null : _deleteTask,
                ),
              if (_isEditing)
                IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: _isLoading ? null : _saveChanges,
                )
              else
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => setState(() => _isEditing = true),
                ),
            ],
          ),
          body: Hero(
            tag: heroTag,
            // Material wrap needed for text style inheritance during flight
            child: Material(
              color: Colors.transparent,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    if (_isEditing)
                      TextField(
                        controller: _titleController,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        decoration: InputDecoration(
                          labelText: TranslationService.get('task_title'),
                          border: const OutlineInputBorder(),
                        ),
                      )
                    else
                      Text(
                        widget.task['title'] ?? 'Untitled',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Metadata Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildInfoChip(
                            Icons.calendar_today,
                            widget.task['due_date']?.substring(0, 10) ??
                                TranslationService.get('no_date'),
                            Colors.blueAccent,
                          ),
                          const SizedBox(width: 12),
                          _buildInfoChip(
                            Icons.flag,
                            (widget.task['priority'] ?? 'medium').toUpperCase(),
                            _getPriorityColor(widget.task['priority']),
                          ),
                          const SizedBox(width: 12),
                          _buildInfoChip(
                            Icons.folder,
                            widget.task['category'] ?? 'General',
                            Theme.of(context).colorScheme.secondary,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Description Section
                    Text(
                      TranslationService.get('description_notes'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isEditing)
                      TextField(
                        controller: _descriptionController,
                        maxLines: 10,
                        style: const TextStyle(fontSize: 16, height: 1.5),
                        decoration: InputDecoration(
                          hintText: TranslationService.get('description'),
                          border: const OutlineInputBorder(),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Text(
                          (widget.task['description'] != null &&
                                  widget.task['description'].isNotEmpty)
                              ? widget.task['description']
                              : TranslationService.get('no_description'),
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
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
            createParticlePath: drawStar,
            colors: const [
              Colors.green,
              Colors.blue,
              Colors.pink,
              Colors.orange,
              Colors.purple,
              Colors.yellow,
            ],
            numberOfParticles: 20,
            gravity: 0.1,
          ),
        ),
      ],
    );
  }

  Path drawStar(Size size) {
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

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case 'high':
        return Colors.redAccent;
      case 'medium':
        return Colors.orangeAccent;
      default:
        return Colors.greenAccent;
    }
  }
}

class _JuicyActionButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color color;

  const _JuicyActionButton({
    required this.icon,
    this.onPressed,
    required this.tooltip,
    required this.color,
  });

  @override
  State<_JuicyActionButton> createState() => _JuicyActionButtonState();
}

class _JuicyActionButtonState extends State<_JuicyActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: IconButton(
        icon: Icon(widget.icon, color: widget.color),
        tooltip: widget.tooltip,
        onPressed: widget.onPressed == null
            ? null
            : () async {
                await _controller.forward();
                await _controller.reverse();
                widget.onPressed?.call();
              },
      ),
    );
  }
}
