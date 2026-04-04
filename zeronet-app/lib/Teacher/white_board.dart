import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';

class WhiteboardScreen extends StatefulWidget {
  const WhiteboardScreen({super.key});

  @override
  State<WhiteboardScreen> createState() =>
      _WhiteboardScreenState();
}

class _WhiteboardScreenState
    extends State<WhiteboardScreen> {
  List<DrawingStroke> strokes = [];

  // DEFAULT THEME COLORS
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // Initial Ink color is now Emerald Green for the Darkboard vibe
  Color _activeColor = const Color(0xFF10B981);
  double _activeWidth = 3.0;

  final GlobalKey _canvasKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark, // Dark Midnight Background
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Darkboard',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.undo, color: emeraldGreen),
            onPressed: () => setState(
              () => strokes.isNotEmpty
                  ? strokes.removeLast()
                  : null,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: Colors.redAccent,
            ),
            onPressed: () =>
                setState(() => strokes.clear()),
          ),
          _buildSaveButton(),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onPanStart: (details) {
                setState(() {
                  strokes.add(
                    DrawingStroke(
                      points: [details.localPosition],
                      color: _activeColor,
                      width: _activeWidth,
                    ),
                  );
                });
              },
              onPanUpdate: (details) {
                setState(() {
                  strokes.last.points.add(
                    details.localPosition,
                  );
                });
              },
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  color: bgDark, // Black Canvas area
                  child: CustomPaint(
                    painter: WhiteboardPainter(
                      strokes: strokes,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
          ),
          _buildBottomTools(),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () async {
          if (strokes.isEmpty) {
            Navigator.pop(context);
            return;
          }
          RenderRepaintBoundary boundary =
              _canvasKey.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
          ui.Image image = await boundary.toImage(
            pixelRatio: 3.0,
          );
          ByteData? byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          Uint8List pngBytes = byteData!.buffer
              .asUint8List();

          final directory =
              await getApplicationDocumentsDirectory();
          final String path =
              '${directory.path}/draw_${DateTime.now().millisecondsSinceEpoch}.png';
          File(path).writeAsBytesSync(pngBytes);

          Navigator.pop(context, path);
        },
        child: const Text(
          'Save',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildBottomTools() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: surfaceDark, // Slate Bottom Bar
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // NEON COLOR PICKERS
            Row(
              children: [
                _colorPicker(emeraldGreen),
                _colorPicker(
                  const Color(0xFF3B82F6),
                ), // Neon Blue
                _colorPicker(
                  const Color(0xFFFACC15),
                ), // Neon Yellow
                _colorPicker(
                  const Color(0xFFF87171),
                ), // Neon Red
                _colorPicker(Colors.white),
              ],
            ),
            // WIDTH PICKERS
            Row(
              children: [
                _widthPicker(2.0),
                _widthPicker(5.0),
                _widthPicker(9.0),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorPicker(Color color) {
    bool isSelected = _activeColor == color;
    return GestureDetector(
      onTap: () => setState(() => _activeColor = color),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: isSelected
              ? color.withOpacity(0.4)
              : Colors.transparent,
          child: CircleAvatar(
            radius: 10,
            backgroundColor: color,
          ),
        ),
      ),
    );
  }

  Widget _widthPicker(double width) {
    bool isSelected = _activeWidth == width;
    return GestureDetector(
      onTap: () => setState(() => _activeWidth = width),
      child: Container(
        margin: const EdgeInsets.only(left: 15),
        width: width + 6,
        height: width + 6,
        decoration: BoxDecoration(
          color: isSelected ? emeraldGreen : Colors.white38,
          shape: BoxShape.circle,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: emeraldGreen.withOpacity(0.5),
                    blurRadius: 5,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

class DrawingStroke {
  final List<Offset> points;
  final Color color;
  final double width;
  DrawingStroke({
    required this.points,
    required this.color,
    required this.width,
  });
}

class WhiteboardPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  WhiteboardPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (var stroke in strokes) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin
            .round // Smother lines
        ..style = PaintingStyle.stroke;

      for (int i = 0; i < stroke.points.length - 1; i++) {
        canvas.drawLine(
          stroke.points[i],
          stroke.points[i + 1],
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) =>
      true;
}
