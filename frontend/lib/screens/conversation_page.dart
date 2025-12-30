import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:avatar_glow/avatar_glow.dart'; // Removed as I used manual animation
import '../services/api_service.dart';

class ConversationPage extends StatefulWidget {
  final ApiService apiService;
  const ConversationPage({super.key, required this.apiService});

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isThinking = false; // Waiting for AI

  String _text = "Tap the mic to start conversation";
  String _lastResponse = "";

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _initTts();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);

    _flutterTts.setCompletionHandler(() {
      setState(() => _isSpeaking = false);
      // Auto-listen after speaking? For hands-free, yes.
      // _listen();
      // But let's make it manual first or delay it.
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _flutterTts.stop();
    _speech.stop();
    super.dispose();
  }

  Future<void> _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          print('onStatus: $val');
          if (val == 'done' || val == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (val) => print('onError: $val'),
      );

      if (available) {
        setState(() {
          _isListening = true;
          _text = "Listening...";
        });
        _speech.listen(
          onResult: (val) {
            setState(() {
              _text = val.recognizedWords;
              if (val.hasConfidenceRating && val.confidence > 0) {
                //
              }
            });

            // Wait for silence or final result?
            // speech_to_text sends partial results.
            if (val.finalResult) {
              setState(() => _isListening = false);
              _processInput(val.recognizedWords);
            }
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  Future<void> _processInput(String input) async {
    if (input.trim().isEmpty) return;

    setState(() => _isThinking = true);

    // Call Backend
    final response = await widget.apiService.chat(input);

    setState(() {
      _isThinking = false;
      _lastResponse = response ?? "Sorry, I didn't get that.";
    });

    _speak(_lastResponse);
  }

  Future<void> _speak(String text) async {
    setState(() => _isSpeaking = true);
    await _flutterTts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Conversation Mode"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.grey),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          const Spacer(),
          // Orb / Visualizer
          Center(
            child: ScaleTransition(
              scale: Tween(begin: 0.9, end: 1.1).animate(
                CurvedAnimation(
                  parent: _pulseController,
                  curve: Curves.easeInOut,
                ),
              ),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening
                      ? Colors.redAccent.withOpacity(0.2)
                      : _isThinking
                      ? Colors.blueAccent.withOpacity(0.2)
                      : _isSpeaking
                      ? Colors.greenAccent.withOpacity(0.2)
                      : primaryColor.withOpacity(0.1),
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening ? Colors.redAccent : primaryColor)
                          .withOpacity(0.4),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: Icon(
                  _isListening
                      ? Icons.mic
                      : _isThinking
                      ? Icons.psychology
                      : _isSpeaking
                      ? Icons.volume_up
                      : Icons.mic_none,
                  size: 80,
                  color: _isListening ? Colors.redAccent : primaryColor,
                ),
              ),
            ),
          ),
          const Spacer(),
          // Text Display
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _isSpeaking ? _lastResponse : _text,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
          const Spacer(flex: 2),
          // Controls
          GestureDetector(
            onTap: _listen,
            child: Container(
              margin: const EdgeInsets.only(bottom: 60),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                _isListening ? Icons.stop : Icons.mic,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
