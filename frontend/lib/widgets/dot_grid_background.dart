import 'package:flutter/material.dart';

class DotGridBackground extends StatelessWidget {
  final Widget child;
  final Color dotColor;
  final double spacing;

  const DotGridBackground({
    super.key,
    required this.child,
    this.dotColor = const Color(0xFFE0E0E0), // Light grey
    this.spacing = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    // Check theme for dot color adjustment
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveDotColor = isDark
        ? Colors.white.withOpacity(0.1)
        : Colors.black.withOpacity(0.05);

    return CustomPaint(
      painter: _DotGridPainter(color: effectiveDotColor, spacing: spacing),
      child: child,
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final Color color;
  final double spacing;

  _DotGridPainter({required this.color, required this.spacing});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
