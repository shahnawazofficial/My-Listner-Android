import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class DrawingCanvasScreen extends StatefulWidget {
  const DrawingCanvasScreen({super.key});

  @override
  State<DrawingCanvasScreen> createState() => _DrawingCanvasScreenState();
}

class _DrawingCanvasScreenState extends State<DrawingCanvasScreen> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];
  Color _selectedColor = const Color(0xFFFFB347);
  double _strokeWidth = 4.0;

  final List<Color> _colors = [
    const Color(0xFFFFB347), // orange/amber
    const Color(0xFFFF6B6B), // red
    const Color(0xFF4ECDC4), // teal
    const Color(0xFF6C63FF), // purple
    Colors.white,
    Colors.black,
  ];

  Future<void> _saveDrawing() async {
    if (_strokes.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        const Rect.fromLTWH(0, 0, 500, 500),
      );

      // Fill background
      final bgPaint = Paint()..color = const Color(0xFF0C1327);
      canvas.drawRect(const Rect.fromLTWH(0, 0, 500, 500), bgPaint);

      // Draw all strokes scaled to 500x500 relative to actual screen size
      final size = MediaQuery.of(context).size;
      final scaleX = 500 / size.width;
      final scaleY = 500 / (size.height - 180); // subtracting toolbar/top height roughly

      final paint = Paint()
        ..color = _selectedColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _strokeWidth * scaleX
        ..style = PaintingStyle.stroke;

      for (final stroke in _strokes) {
        if (stroke.isEmpty) continue;
        final path = Path();
        path.moveTo(stroke.first.dx * scaleX, stroke.first.dy * scaleY);
        for (int i = 1; i < stroke.length; i++) {
          path.lineTo(stroke[i].dx * scaleX, stroke[i].dy * scaleY);
        }
        canvas.drawPath(path, paint);
      }

      final picture = recorder.endRecording();
      final img = await picture.toImage(500, 500);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final filename = '${const Uuid().v4()}.png';
      final file = File('${tempDir.path}/$filename');
      await file.writeAsBytes(bytes);

      if (mounted) {
        Navigator.of(context).pop(file.path);
      }
    } catch (e) {
      debugPrint('Error saving drawing: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C1327),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C1327),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Sketchpad',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo, color: Colors.white),
            onPressed: () {
              if (_strokes.isNotEmpty) {
                setState(() {
                  _strokes.removeLast();
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            onPressed: () {
              setState(() {
                _strokes.clear();
                _currentStroke.clear();
              });
            },
          ),
          TextButton(
            onPressed: _saveDrawing,
            child: const Text(
              'Done',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w700,
                color: Color(0xFF6C63FF),
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onPanStart: (details) {
                setState(() {
                  _currentStroke = [details.localPosition];
                  _strokes.add(_currentStroke);
                });
              },
              onPanUpdate: (details) {
                setState(() {
                  _currentStroke.add(details.localPosition);
                });
              },
              onPanEnd: (_) {
                _currentStroke = [];
              },
              child: CustomPaint(
                painter: _CanvasPainter(
                  strokes: _strokes,
                  color: _selectedColor,
                  strokeWidth: _strokeWidth,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF1E2D50),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Size',
                        style: TextStyle(
                          color: Colors.white70,
                          fontFamily: 'Nunito',
                          fontSize: 14,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _strokeWidth,
                          min: 1.0,
                          max: 12.0,
                          activeColor: const Color(0xFF6C63FF),
                          inactiveColor: Colors.white12,
                          onChanged: (val) {
                            setState(() => _strokeWidth = val);
                          },
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _colors.map((color) {
                      final isSelected = _selectedColor == color;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _selectedColor = color);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Colors.white : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: color.withAlpha(100),
                                      blurRadius: 8,
                                    )
                                  ]
                                : [],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter({
    required this.strokes,
    required this.color,
    required this.strokeWidth,
  });

  final List<List<Offset>> strokes;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = Path();
      path.moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
