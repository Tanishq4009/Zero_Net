import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:zero_net_final/Teacher/file_selection.dart'; // Tera FileService logic
import 'package:zero_net_final/Teacher/white_board.dart';
import 'package:zero_net_final/content_database.dart';

class CreateLessonScreen extends StatefulWidget {
  const CreateLessonScreen({super.key});

  @override
  State<CreateLessonScreen> createState() =>
      _CreateLessonScreenState();
}

class _CreateLessonScreenState
    extends State<CreateLessonScreen> {
  // --- Controllers ---
  final TextEditingController _titleController =
      TextEditingController();
  final TextEditingController _notesController =
      TextEditingController();

  // --- State Variables ---
  String _selectedSubject = 'Science';
  int _selectedContent = 0; // 1: PDF, 2: Video, 3: Draw
  File? _attachedFile;
  String? _attachedFileName;

  // Theme Colors
  final Color primaryBlue = const Color(0xFF2D4990);
  final Color lightBlueBg = const Color(0xFFF0F4FF);

  // --- Logic: File Picking (PDF/Video) ---
  Future<void> _handleFilePick(
    FileType type,
    int selectionIndex,
  ) async {
    File? file = await FileService.pickAndSaveFile(type);
    if (file != null) {
      setState(() {
        _attachedFile = file;
        _attachedFileName = p.basename(file.path);
        _selectedContent = selectionIndex;
      });
      _showSnackBar(
        "${type == FileType.video ? 'Video' : 'PDF'} Attached!",
      );
    }
  }

  // --- Logic: Database Save ---
  void _saveLesson() async {
    if (_titleController.text.trim().isEmpty) {
      _showSnackBar("Please enter a lesson title!");
      return;
    }
    if (_attachedFile == null) {
      _showSnackBar(
        "Please attach some content (PDF, Video, or Drawing)!",
      );
      return;
    }

    String contentType = "PDF";
    if (_selectedContent == 2) contentType = "Video";
    if (_selectedContent == 3) contentType = "Draw";

    // DB save call
    await ContentDatabase.instance.saveFullLesson(
      title: _titleController.text.trim(),
      subject: _selectedSubject,
      filePath: _attachedFile!.path,
      type: contentType,
      notes: _notesController.text.trim(),
    );

    _showSnackBar("Lesson Saved Locally!");
    Navigator.pop(context);
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: primaryBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          "Create Lesson",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('LESSON TITLE'),
            const SizedBox(height: 8),
            _buildTextField(
              hintText: 'e.g. Intro to Hardware',
              controller: _titleController,
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('SUBJECT'),
            const SizedBox(height: 8),
            _buildDropdownField(),
            const SizedBox(height: 24),

            _buildSectionTitle('UPLOAD CONTENT'),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                _contentTile(
                  Icons.picture_as_pdf,
                  'PDF',
                  1,
                  Colors.red,
                  FileType.custom,
                ),
                _contentTile(
                  Icons.videocam,
                  'Video',
                  2,
                  Colors.blue,
                  FileType.video,
                ),
                _contentTile(
                  Icons.brush,
                  'Draw',
                  3,
                  Colors.purple,
                  null,
                ),
              ],
            ),

            // File Preview Area
            if (_attachedFile != null) _buildFilePreview(),

            const SizedBox(height: 24),
            _buildSectionTitle('NOTES'),
            const SizedBox(height: 8),
            _buildTextField(
              hintText: 'Add instructions for students...',
              maxLines: 4,
              controller: _notesController,
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _saveLesson,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                minimumSize: const Size(
                  double.infinity,
                  55,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "SAVE LESSON",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET COMPONENTS ---

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.blueGrey,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _contentTile(
    IconData icon,
    String label,
    int index,
    Color color,
    FileType? type,
  ) {
    bool isSelected = _selectedContent == index;
    return GestureDetector(
      onTap: () async {
        if (index == 3) {
          final String? path = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (c) => const WhiteboardScreen(),
            ),
          );
          if (path != null) {
            setState(() {
              _attachedFile = File(path);
              _attachedFileName = p.basename(path);
              _selectedContent = 3;
            });
          }
        } else {
          _handleFilePick(type!, index);
        }
      },
      child: Container(
        width: (MediaQuery.of(context).size.width - 64) / 3,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? lightBlueBg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primaryBlue
                : Colors.grey.withAlpha(30),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? primaryBlue : color,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? primaryBlue
                    : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilePreview() {
    IconData previewIcon = _selectedContent == 1
        ? Icons.picture_as_pdf
        : (_selectedContent == 2
              ? Icons.play_circle
              : Icons.brush);

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.green.withAlpha(50),
        ),
      ),
      child: Row(
        children: [
          Icon(previewIcon, color: primaryBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _attachedFileName ?? "",
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.cancel,
              color: Colors.grey,
              size: 22,
            ),
            onPressed: () => setState(() {
              _attachedFile = null;
              _selectedContent = 0;
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String hintText,
    int maxLines = 1,
    TextEditingController? controller,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.grey.withAlpha(30),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryBlue),
        ),
      ),
    );
  }

  Widget _buildDropdownField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withAlpha(30),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          initialValue: _selectedSubject,
          decoration: InputDecoration(
            border: InputBorder.none,
          ),
          items: ['Science', 'Maths', 'History', 'Art']
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s),
                ),
              )
              .toList(),
          onChanged: (v) =>
              setState(() => _selectedSubject = v!),
        ),
      ),
    );
  }
}
