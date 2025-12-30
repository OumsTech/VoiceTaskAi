import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/translation_service.dart';

class AddTaskDialog extends StatefulWidget {
  final ApiService apiService;
  final VoidCallback onRefresh;

  const AddTaskDialog({
    super.key,
    required this.apiService,
    required this.onRefresh,
  });

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final tCtrl = TextEditingController();
  final dCtrl = TextEditingController();

  Future<void> _createTask() async {
    if (tCtrl.text.isNotEmpty) {
      await widget.apiService.createManualTask(tCtrl.text, dCtrl.text);
      widget.onRefresh();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(TranslationService.get('new_task')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: tCtrl,
            decoration: InputDecoration(
              labelText: TranslationService.get('task_title'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: dCtrl,
            decoration: InputDecoration(
              labelText: TranslationService.get('description'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(TranslationService.get('cancel')),
        ),
        ElevatedButton(
          onPressed: _createTask,
          child: Text(TranslationService.get('create')),
        ),
      ],
    );
  }
}
