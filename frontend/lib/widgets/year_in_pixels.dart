import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class YearInPixels extends StatefulWidget {
  final ApiService apiService;
  const YearInPixels({super.key, required this.apiService});

  @override
  State<YearInPixels> createState() => _YearInPixelsState();
}

class _YearInPixelsState extends State<YearInPixels> {
  Map<String, String> _moodMap = {}; // "YYYY-MM-DD" -> "mood"
  bool _isLoading = true;

  final Map<String, Color> _moodColors = {
    'great': Colors.greenAccent,
    'good': Colors.lightGreen,
    'okay': Colors.yellowAccent,
    'tired': Colors.orangeAccent[100]!,
    'bad': Colors.redAccent,
  };

  @override
  void initState() {
    super.initState();
    _fetchMoods();
  }

  Future<void> _fetchMoods() async {
    final moods = await widget.apiService.fetchMoods();
    if (mounted) {
      final map = <String, String>{};
      for (var m in moods) {
        // m['date'] is YYYY-MM-DD
        map[m['date']] = m['mood'];
      }
      setState(() {
        _moodMap = map;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Year in Pixels",
            style: GoogleFonts.kalam(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          // Heatmap Grid (Scrollable horizontally)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Month Labels Column
                Column(
                  children: [
                    const SizedBox(
                      height: 20,
                    ), // align with first row of squares
                    ...List.generate(12, (index) {
                      return Container(
                        height: 20,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          _monthName(index + 1),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(width: 8),
                // Days Grid
                Column(
                  children: [
                    // Day Numbers Row
                    Row(
                      children: List.generate(31, (index) {
                        return Container(
                          width: 20,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          child: Center(
                            child: Text(
                              "${index + 1}",
                              style: GoogleFonts.inter(
                                fontSize: 8,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    // Grid
                    ...List.generate(12, (monthIdx) {
                      final month = monthIdx + 1;
                      return Row(
                        children: List.generate(31, (dayIdx) {
                          final day = dayIdx + 1;
                          final dateStr = _formatDate(
                            DateTime.now().year,
                            month,
                            day,
                          );
                          final isValidDate = _isValidDate(
                            DateTime.now().year,
                            month,
                            day,
                          );

                          if (!isValidDate) {
                            return Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.all(2),
                              color: Colors
                                  .transparent, // Empty for invalid days (Feb 30)
                            );
                          }

                          final mood = _moodMap[dateStr];
                          final color = mood != null
                              ? _moodColors[mood]
                              : Colors.grey.withOpacity(0.1);

                          return Tooltip(
                            message: "$dateStr: ${mood ?? 'No record'}",
                            child: Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _moodColors.entries.map((e) {
              return Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: e.value,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(e.key, style: GoogleFonts.inter(fontSize: 10)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _monthName(int m) {
    const list = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    return list[m - 1];
  }

  String _formatDate(int y, int m, int d) {
    return "$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}";
  }

  bool _isValidDate(int y, int m, int d) {
    if (m == 2) {
      if (d > 29) return false;
      if (d == 29 && !((y % 4 == 0 && y % 100 != 0) || y % 400 == 0))
        return false;
    }
    if (d == 31 && [2, 4, 6, 9, 11].contains(m)) return false;
    return true;
  }
}
