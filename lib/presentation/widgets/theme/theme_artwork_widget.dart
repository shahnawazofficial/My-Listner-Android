import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:my_listener/core/theme/custom_theme.dart';

class ThemeArtworkWidget extends StatefulWidget {
  const ThemeArtworkWidget({
    super.key,
    required this.artworkType,
    this.primaryColor = const Color(0xFF4DBEFF),
  });

  final ThemeArtworkType artworkType;
  final Color primaryColor;

  @override
  State<ThemeArtworkWidget> createState() => _ThemeArtworkWidgetState();
}

class _ThemeArtworkWidgetState extends State<ThemeArtworkWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final val = _animController.value;

        switch (widget.artworkType) {
          case ThemeArtworkType.midnightMountain:
            return Stack(
              children: [
                // Starfield painter
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: size.height * 0.55,
                  child: CustomPaint(
                    painter: _StarfieldPainter(val, const Color(0xFFD4E8FF)),
                  ),
                ),
                // Mountain range
                Positioned(
                  top: size.height * 0.22,
                  left: 0,
                  right: 0,
                  child: CustomPaint(
                    size: Size(size.width, size.height * 0.22),
                    painter: _MountainPainter(
                      mountain1: const Color(0xFF1C2E4A),
                      mountain2: const Color(0xFF152238),
                    ),
                  ),
                ),
              ],
            );

          case ThemeArtworkType.pinkDream:
            return Stack(
              children: [
                // Twinkling pink stars
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: size.height * 0.55,
                  child: CustomPaint(
                    painter: _StarfieldPainter(val, const Color(0xFFFFD1DC)),
                  ),
                ),
                // Soft drifting clouds
                Positioned(
                  top: size.height * 0.15,
                  left: 0,
                  right: 0,
                  height: size.height * 0.35,
                  child: CustomPaint(
                    painter: _CloudsPainter(val),
                  ),
                ),
              ],
            );

          case ThemeArtworkType.purpleNight:
            return Stack(
              children: [
                // Twinkling stars
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: size.height * 0.55,
                  child: CustomPaint(
                    painter: _StarfieldPainter(val, const Color(0xFFE9D5FF)),
                  ),
                ),
                // Glowing crescent moon
                Positioned(
                  top: size.height * 0.1,
                  left: 0,
                  right: 0,
                  height: size.height * 0.25,
                  child: CustomPaint(
                    painter: _MoonPainter(val),
                  ),
                ),
                // Silhouetted purple hills
                Positioned(
                  top: size.height * 0.24,
                  left: 0,
                  right: 0,
                  child: CustomPaint(
                    size: Size(size.width, size.height * 0.20),
                    painter: _MountainPainter(
                      mountain1: const Color(0xFF2E1065),
                      mountain2: const Color(0xFF1E1B4B),
                      showSnowCaps: false,
                    ),
                  ),
                ),
              ],
            );

          case ThemeArtworkType.oceanBlue:
            return Stack(
              children: [
                // Twinkling white stars (representing shining water drops/light reflection)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: size.height * 0.55,
                  child: CustomPaint(
                    painter: _StarfieldPainter(val, Colors.white),
                  ),
                ),
                // Dynamic Ocean waves
                Positioned(
                  bottom: size.height * 0.35, // waves under the header
                  left: 0,
                  right: 0,
                  height: size.height * 0.18,
                  child: CustomPaint(
                    painter: _WavesPainter(val, widget.primaryColor),
                  ),
                ),
              ],
            );

          case ThemeArtworkType.sunset:
            return Stack(
              children: [
                // Sunset sun setting & dark hills
                Positioned(
                  top: size.height * 0.14,
                  left: 0,
                  right: 0,
                  height: size.height * 0.36,
                  child: CustomPaint(
                    painter: _SunsetPainter(val),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

// ─── Starfield Painter ────────────────────────────────────────────────────────

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.t, this.starColor);
  final double t;
  final Color starColor;

  static final _rng = math.Random(1337);
  static final List<Offset> _positions = List.generate(
    50,
    (_) => Offset(_rng.nextDouble(), _rng.nextDouble()),
  );
  static final List<double> _sizes = List.generate(
    50,
    (_) => _rng.nextDouble() * 2 + 0.5,
  );
  static final List<double> _phases = List.generate(
    50,
    (_) => _rng.nextDouble() * math.pi * 2,
  );

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _positions.length; i++) {
      final alpha = (0.3 + 0.7 * math.sin(_phases[i] + t * math.pi * 2)).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = starColor.withAlpha((alpha * 220).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(_positions[i].dx * size.width, _positions[i].dy * size.height),
        _sizes[i],
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.t != t || old.starColor != starColor;
}

// ─── Mountain Painter ─────────────────────────────────────────────────────────

class _MountainPainter extends CustomPainter {
  _MountainPainter({
    required this.mountain1,
    required this.mountain2,
    this.showSnowCaps = true,
  });

  final Color mountain1;
  final Color mountain2;
  final bool showSnowCaps;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back mountain range
    final backPaint = Paint()
      ..color = mountain2
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.55)
      ..lineTo(w * 0.12, h * 0.18)
      ..lineTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.35, h * 0.05)
      ..lineTo(w * 0.50, h * 0.35)
      ..lineTo(w * 0.62, h * 0.10)
      ..lineTo(w * 0.78, h * 0.45)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w, h * 0.38)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backPath, backPaint);

    // Front mountain range
    final frontPaint = Paint()
      ..color = mountain1
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.72)
      ..lineTo(w * 0.08, h * 0.45)
      ..lineTo(w * 0.18, h * 0.65)
      ..lineTo(w * 0.28, h * 0.30)
      ..lineTo(w * 0.40, h * 0.60)
      ..lineTo(w * 0.52, h * 0.38)
      ..lineTo(w * 0.65, h * 0.68)
      ..lineTo(w * 0.75, h * 0.48)
      ..lineTo(w * 0.85, h * 0.72)
      ..lineTo(w * 0.93, h * 0.55)
      ..lineTo(w, h * 0.70)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(frontPath, frontPaint);

    if (showSnowCaps) {
      // Snow caps on front mountains
      final snowPaint = Paint()
        ..color = const Color(0x24D4E8FF)
        ..style = PaintingStyle.fill;
      _drawSnowCap(canvas, snowPaint, Offset(w * 0.28, h * 0.30), 14);
      _drawSnowCap(canvas, snowPaint, Offset(w * 0.52, h * 0.38), 12);
      _drawSnowCap(canvas, snowPaint, Offset(w * 0.75, h * 0.48), 10);
      _drawSnowCap(canvas, snowPaint, Offset(w * 0.93, h * 0.55), 9);
    }
  }

  void _drawSnowCap(Canvas canvas, Paint paint, Offset peak, double size) {
    final path = Path()
      ..moveTo(peak.dx, peak.dy)
      ..lineTo(peak.dx - size, peak.dy + size * 1.4)
      ..lineTo(peak.dx + size, peak.dy + size * 1.4)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MountainPainter old) => false;
}

// ─── Clouds Painter ───────────────────────────────────────────────────────────

class _CloudsPainter extends CustomPainter {
  final double pulse;
  _CloudsPainter(this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = Colors.white.withAlpha(90)
      ..style = PaintingStyle.fill;

    void drawCloud(double x, double y, double r) {
      canvas.drawCircle(Offset(x, y), r, paint);
      canvas.drawCircle(Offset(x - r * 0.6, y + r * 0.1), r * 0.7, paint);
      canvas.drawCircle(Offset(x + r * 0.6, y + r * 0.1), r * 0.7, paint);
      canvas.drawCircle(Offset(x - r * 1.1, y + r * 0.3), r * 0.5, paint);
      canvas.drawCircle(Offset(x + r * 1.1, y + r * 0.3), r * 0.5, paint);
    }

    drawCloud(w * 0.3 + math.sin(pulse * 2 * math.pi) * 12, h * 0.2, 26);
    drawCloud(w * 0.75 + math.cos(pulse * 2 * math.pi) * 10, h * 0.4, 22);
    drawCloud(w * 0.15 + math.cos(pulse * 2 * math.pi) * 8, h * 0.6, 18);
  }

  @override
  bool shouldRepaint(covariant _CloudsPainter oldDelegate) => true;
}

// ─── Moon Painter ─────────────────────────────────────────────────────────────

class _MoonPainter extends CustomPainter {
  final double pulse;
  _MoonPainter(this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final moonCenter = Offset(w * 0.8, h * 0.2);
    final moonRadius = 24.0;
    
    // Draw glow
    final glowPaint = Paint()
      ..color = const Color(0xFFE9D5FF).withAlpha((25 + pulse * 25).round())
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(moonCenter, moonRadius + 8, glowPaint);

    // Draw crescent shape
    final moonPaint = Paint()
      ..color = const Color(0xFFF5F3FF)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: moonRadius));
    
    final subtractPath = Path()
      ..addOval(Rect.fromCircle(center: Offset(moonCenter.dx - 9, moonCenter.dy - 5), radius: moonRadius));

    final crescentPath = Path.combine(PathOperation.difference, path, subtractPath);
    canvas.drawPath(crescentPath, moonPaint);
  }

  @override
  bool shouldRepaint(covariant _MoonPainter oldDelegate) => true;
}

// ─── Waves Painter ────────────────────────────────────────────────────────────

class _WavesPainter extends CustomPainter {
  final double animationValue;
  final Color primaryColor;
  _WavesPainter(this.animationValue, this.primaryColor);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint1 = Paint()
      ..color = primaryColor.withAlpha(45)
      ..style = PaintingStyle.fill;
    final paint2 = Paint()
      ..color = primaryColor.withAlpha(80)
      ..style = PaintingStyle.fill;

    // Draw wave 1
    final path1 = Path()..moveTo(0, h);
    for (double x = 0; x <= w; x++) {
      final y = h * 0.5 + math.sin((x / w * 2.5 * math.pi) + (animationValue * 2 * math.pi)) * 10;
      path1.lineTo(x, y);
    }
    path1.lineTo(w, h);
    path1.close();
    canvas.drawPath(path1, paint1);

    // Draw wave 2
    final path2 = Path()..moveTo(0, h);
    for (double x = 0; x <= w; x++) {
      final y = h * 0.65 + math.cos((x / w * 2.2 * math.pi) - (animationValue * 2 * math.pi)) * 8;
      path2.lineTo(x, y);
    }
    path2.lineTo(w, h);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant _WavesPainter oldDelegate) => true;
}

// ─── Sunset Painter ───────────────────────────────────────────────────────────

class _SunsetPainter extends CustomPainter {
  final double pulse;
  _SunsetPainter(this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Draw setting sun
    final sunCenter = Offset(w * 0.5, h * 0.52);
    final sunRadius = 40 + pulse * 3;
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE57F),
          const Color(0xFFFF9100).withAlpha(190),
          const Color(0xFFFF3D00).withAlpha(0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius * 2.2));
    canvas.drawCircle(sunCenter, sunRadius * 2.2, sunPaint);

    // Draw dark red hills
    final hillPaint1 = Paint()..color = const Color(0xFF420808);
    final hillPath1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.65)
      ..quadraticBezierTo(w * 0.35, h * 0.5, w * 0.7, h * 0.68)
      ..quadraticBezierTo(w * 0.85, h * 0.75, w, h * 0.62)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(hillPath1, hillPaint1);

    final hillPaint2 = Paint()..color = const Color(0xFF280000);
    final hillPath2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.4, h * 0.68, w * 0.65, h * 0.76)
      ..quadraticBezierTo(w * 0.85, h * 0.82, w, h * 0.72)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(hillPath2, hillPaint2);
  }

  @override
  bool shouldRepaint(covariant _SunsetPainter oldDelegate) => true;
}
