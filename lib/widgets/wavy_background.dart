import 'package:flutter/material.dart';
import '../theme/mochi_theme.dart';

class WavyBackground extends StatelessWidget {
  final Widget child;
  const WavyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: MochiTheme.mainGradient,
      child: Stack(
        children: [
          // Top Left & Right Glowing Shapes (IgnorePointer taake touch block na ho)
          IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: -40,
                  left: -50,
                  child: Container(
                    width: 200,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          MochiTheme.neonBlue.withOpacity(0.5),
                          MochiTheme.neonPurple.withOpacity(0.2),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: MochiTheme.neonBlue.withOpacity(0.4),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 20,
                  right: -60,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MochiTheme.neonPurple.withOpacity(0.25),
                      boxShadow: [
                        BoxShadow(
                          color: MochiTheme.neonPurple.withOpacity(0.3),
                          blurRadius: 50,
                        ),
                      ],
                    ),
                  ),
                ),
                // Bottom Glowing Waves
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 140,
                  child: CustomPaint(
                    painter: BottomWavePainter(),
                  ),
                ),
              ],
            ),
          ),

          // Main Screen Content
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..shader = LinearGradient(
        colors: [
          MochiTheme.neonPink.withOpacity(0.6),
          MochiTheme.neonPurple.withOpacity(0.7),
          MochiTheme.neonBlue.withOpacity(0.6),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path1 = Path()
      ..moveTo(0, size.height * 0.35)
      ..quadraticBezierTo(size.width * 0.25, 0, size.width * 0.55, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.85, size.height * 0.85, size.width, size.height * 0.3)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path1, paint1);

    final paint2 = Paint()
      ..shader = LinearGradient(
        colors: [
          MochiTheme.neonPurple.withOpacity(0.8),
          MochiTheme.neonBlue.withOpacity(0.85),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path2 = Path()
      ..moveTo(0, size.height * 0.65)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.9, size.width * 0.65, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.85, size.height * 0.15, size.width, size.height * 0.4)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}