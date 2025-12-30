import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';

class FocusModePage extends StatefulWidget {
  final Map<String, dynamic> task;

  const FocusModePage({super.key, required this.task});

  @override
  State<FocusModePage> createState() => _FocusModePageState();
}

class _FocusModePageState extends State<FocusModePage>
    with WidgetsBindingObserver {
  late Timer _timer;
  int _minutes = 25;
  int _seconds = 0;
  bool _isRunning = false;
  bool _isFinished = false;
  double _progress = 0.0;

  // Gamification: Plant Growth
  // 0: Seed, 1: Sprout, 2: Small Tree, 3: Big Tree
  int _plantStage = 0;
  bool _treeDead = false;

  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isRunning) _timer.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If user leaves the app while timer is running, the tree dies!
    if (state == AppLifecycleState.paused && _isRunning && !_isFinished) {
      setState(() {
        _isRunning = false;
        _timer.cancel();
        _treeDead = true;
      });
    }
  }

  void _startTimer() {
    if (_treeDead) return; // Game over

    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds > 0) {
        setState(() => _seconds--);
      } else {
        if (_minutes > 0) {
          setState(() {
            _minutes--;
            _seconds = 59;
          });
        } else {
          _timer.cancel();
          _onFinish();
        }
      }
      _updateProgress();
    });
  }

  void _pauseTimer() {
    if (_isRunning) {
      _timer.cancel();
      setState(() => _isRunning = false);
    }
  }

  void _updateProgress() {
    const totalSeconds = 25 * 60;
    final currentSeconds = (_minutes * 60) + _seconds;
    final elapsed = totalSeconds - currentSeconds;

    setState(() {
      _progress = elapsed / totalSeconds;

      // Update Plant Stage
      if (_progress < 0.25)
        _plantStage = 0; // Seed
      else if (_progress < 0.50)
        _plantStage = 1; // Sprout
      else if (_progress < 0.75)
        _plantStage = 2; // Small Tree
      else
        _plantStage = 3; // Big Tree
    });
  }

  void _onFinish() {
    setState(() {
      _isRunning = false;
      _isFinished = true;
      _plantStage = 4; // Completed (Flower/Fruit)
    });
    _confettiController.play();
  }

  IconData _getPlantIcon() {
    if (_treeDead) return Icons.local_fire_department; // Dead
    if (_isFinished) return Icons.emoji_events; // Win

    switch (_plantStage) {
      case 0:
        return Icons.grain; // Seed
      case 1:
        return Icons.grass; // Sprout
      case 2:
        return Icons.nature; // Tree
      case 3:
        return Icons.forest; // Big Tree
      default:
        return Icons.grain;
    }
  }

  Color _getPlantColor() {
    if (_treeDead) return Colors.red;
    if (_isFinished) return Colors.amber;
    return Colors.greenAccent;
  }

  String _getMotivationalText() {
    if (_treeDead) return "Oh no! You left and the tree withered.";
    if (_isFinished) return "Focus Session Complete!";
    if (_isRunning) return "Keep focusing to grow your tree!";
    return "Ready to plant a tree?";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141416),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            if (_isRunning) {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Stop Focus?"),
                  content: const Text("Your tree will stop growing."),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      child: const Text(
                        "Stop",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [Colors.green, Colors.blue, Colors.orange],
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Task Title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    widget.task['title'] ?? "Focus Task",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Gamification Container
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: _getPlantColor().withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _getPlantColor().withOpacity(0.5),
                      width: 4,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      _getPlantIcon(),
                      size: 100,
                      color: _getPlantColor(),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Timer
                Text(
                  "${_minutes.toString().padLeft(2, '0')}:${_seconds.toString().padLeft(2, '0')}",
                  style: GoogleFonts.robotoMono(
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  _getMotivationalText(),
                  style: GoogleFonts.inter(
                    color: Colors.grey[400],
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 50),

                // Controls
                if (!_isFinished && !_treeDead)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!_isRunning)
                        ElevatedButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: const Text("Start Focus"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                          ),
                          onPressed: _startTimer,
                        )
                      else
                        ElevatedButton.icon(
                          icon: const Icon(Icons.pause),
                          label: const Text("Pause"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orangeAccent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 16,
                            ),
                          ),
                          onPressed: _pauseTimer,
                        ),
                    ],
                  ),

                if (_treeDead)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _treeDead = false;
                        _minutes = 25;
                        _seconds = 0;
                        _progress = 0;
                        _plantStage = 0;
                      });
                    },
                    child: const Text("Try Again (Reset)"),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
