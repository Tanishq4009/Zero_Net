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
  Color _activeColor = const Color(0xFF1E293B);
  double _activeWidth = 3.0;

  // GlobalKey for Screenshot logic
  final GlobalKey _canvasKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Whiteboard',
          style: TextStyle(color: Colors.black),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.undo,
              color: Color(0xFF2D4990),
            ),
            onPressed: () => setState(
              () => strokes.isNotEmpty
                  ? strokes.removeLast()
                  : null,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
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
              // RepaintBoundary screenshot capture karne mein madad karta hai
              child: RepaintBoundary(
                key: _canvasKey,
                child: CustomPaint(
                  painter: WhiteboardPainter(
                    strokes: strokes,
                  ),
                  size: Size.infinite,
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
          backgroundColor: const Color(0xFF4CAF50),
        ),
        onPressed: () async {
          if (strokes.isEmpty) {
            Navigator.pop(context);
            return;
          }
          // Screenshot capture logic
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

          // Local storage mein save karna
          final directory =
              await getApplicationDocumentsDirectory();
          final String path =
              '${directory.path}/draw_${DateTime.now().millisecondsSinceEpoch}.png';
          File(path).writeAsBytesSync(pngBytes);

          // Path wapas bhejna CreateLessonScreen ko
          Navigator.pop(context, path);
        },
        child: const Text(
          'Save',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  // ... (Baki UI Methods: _buildBottomTools, _colorPicker, _widthPicker same rahenge) ...
  Widget _buildBottomTools() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 16,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FD),
        border: Border(
          top: BorderSide(color: Colors.grey.withAlpha(20)),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                _colorPicker(const Color(0xFF1E293B)),
                _colorPicker(Colors.blue),
                _colorPicker(Colors.green),
                _colorPicker(Colors.red),
              ],
            ),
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
      child: CircleAvatar(
        radius: 14,
        backgroundColor: isSelected
            ? color.withOpacity(0.3)
            : Colors.transparent,
        child: CircleAvatar(
          radius: 10,
          backgroundColor: color,
        ),
      ),
    );
  }

  Widget _widthPicker(double width) {
    return GestureDetector(
      onTap: () => setState(() => _activeWidth = width),
      child: Container(
        margin: const EdgeInsets.only(left: 10),
        width: width + 5,
        height: width + 5,
        decoration: const BoxDecoration(
          color: Colors.black,
          shape: BoxShape.circle,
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
