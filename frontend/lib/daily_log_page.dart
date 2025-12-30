import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'services/api_service.dart';

class DailyLogPage extends StatefulWidget {
  final ApiService apiService;
  const DailyLogPage({super.key, required this.apiService});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  List<dynamic> _entries = [];
  bool _isLoading = true;
  bool _isRecording = false;
  final AudioRecorder _audioRecorder = AudioRecorder();

  @override
  void initState() {
    super.initState();
    _fetchEntries();
  }

  Future<void> _fetchEntries() async {
    setState(() => _isLoading = true);
    final entries = await widget.apiService.fetchJournalEntries();
    if (mounted) {
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      setState(() => _isRecording = false);
      if (path != null) {
        _showLoading("Generating AI Summary...");
        bool success = await widget.apiService.createJournalEntry(path);
        if (success) {
          _fetchEntries();
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text("Entry Created!")));
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text("Failed to create entry")));
          }
        }
      }
    } else {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path =
            '${dir.path}/journal_${DateTime.now().millisecondsSinceEpoch}.m4a';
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
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 16),
            Text(msg),
          ],
        ),
        duration: Duration(seconds: 10), // Long duration for AI processing
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _entries.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: EdgeInsets.all(24),
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                return _buildEntryCard(_entries[index]);
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _toggleRecording,
        backgroundColor: _isRecording
            ? Colors.red
            : Theme.of(context).primaryColor,
        icon: Icon(_isRecording ? Icons.stop : Icons.mic),
        label: Text(_isRecording ? "Stop & Generate" : "Log Day"),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.book, size: 64, color: Colors.grey.withOpacity(0.3)),
          SizedBox(height: 16),
          Text(
            "No Daily Logs yet",
            style: GoogleFonts.kalam(color: Colors.grey, fontSize: 18),
          ),
          SizedBox(height: 8),
          Text(
            "Tap the mic to tell me about your day!",
            style: GoogleFonts.inter(color: Colors.grey, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(dynamic entry) {
    final date = DateTime.parse(entry['date']);
    return Container(
      margin: EdgeInsets.only(bottom: 24),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateFormat('MMM d, yyyy').format(date),
                style: GoogleFonts.kalam(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              Spacer(),
              Text(
                DateFormat('HH:mm').format(date),
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          Divider(height: 24),
          Text(
            entry['summary'],
            style: GoogleFonts.inter(fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }
}
