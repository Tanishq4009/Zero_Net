import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:zero_net_final/Teacher/file_selection.dart';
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

  // THEME COLORS (Consistent Matrix Theme)
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color textSecondary = Colors.white38;

  // --- Logic: File Picking (UNCHANGED) ---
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

  // --- Logic: Database Save (UNCHANGED) ---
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

    await ContentDatabase.instance.saveFullLesson(
      title: _titleController.text.trim(),
      subject: _selectedSubject,
      filePath: _attachedFile!.path,
      type: contentType,
      notes: _notesController.text.trim(),
    );

    _showSnackBar("Lesson Initialized Successfully!");
    Navigator.pop(context);
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: emeraldGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('LESSON DATA TITLE'),
            const SizedBox(height: 10),
            _buildTextField(
              hintText: 'e.g. Intro to Hardware v1.0',
              controller: _titleController,
            ),
            const SizedBox(height: 30),

            _buildSectionLabel(
              'KNOWLEDGE DOMAIN (SUBJECT)',
            ),
            const SizedBox(height: 10),
            _buildDropdownField(),
            const SizedBox(height: 30),

            _buildSectionLabel('CONTENT INITIALIZATION'),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                _contentTile(
                  Icons.picture_as_pdf_rounded,
                  'PDF',
                  1,
                  Colors.redAccent,
                  FileType.custom,
                ),
                _contentTile(
                  Icons.videocam_rounded,
                  'Video',
                  2,
                  Colors.blueAccent,
                  FileType.video,
                ),
                _contentTile(
                  Icons.brush_rounded,
                  'Darkboard',
                  3,
                  Colors.purpleAccent,
                  null,
                ),
              ],
            ),

            // File Preview Area (Neon Styled)
            if (_attachedFile != null) _buildFilePreview(),

            const SizedBox(height: 30),
            _buildSectionLabel('INSTRUCTOR NOTES'),
            const SizedBox(height: 10),
            _buildTextField(
              hintText:
                  'Enter secure instructions for clients...',
              maxLines: 4,
              controller: _notesController,
            ),
            const SizedBox(height: 40),

            ElevatedButton(
              onPressed: _saveLesson,
              style: ElevatedButton.styleFrom(
                backgroundColor: emeraldGreen,
                foregroundColor: bgDark,
                minimumSize: const Size(
                  double.infinity,
                  60,
                ),
                elevation: 8,
                shadowColor: emeraldGreen.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                "SAVE DATA NODE",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      leadingWidth: 70,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: emeraldGreen.withOpacity(0.2),
            ),
          ),
          child: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: emeraldGreen,
              size: 18,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      title: const Text(
        "Initialize Lesson",
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: emeraldGreen.withOpacity(0.7),
        letterSpacing: 1.5,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: (MediaQuery.of(context).size.width - 64) / 3,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected
              ? emeraldGreen.withOpacity(0.1)
              : surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? emeraldGreen
                : Colors.white.withOpacity(0.05),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: emeraldGreen.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? emeraldGreen
                  : color.withOpacity(0.7),
              size: 30,
            ),
            const SizedBox(height: 10),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: isSelected
                    ? emeraldGreen
                    : Colors.white60,
                letterSpacing: 1,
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
              ? Icons.play_circle_filled_rounded
              : Icons.draw_rounded);

    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: emeraldGreen.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(previewIcon, color: emeraldGreen, size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              _attachedFileName ?? "",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.cancel_rounded,
              color: Colors.white24,
              size: 20,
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
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: Colors.black.withOpacity(0.2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.05),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: emeraldGreen,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          dropdownColor: surfaceDark,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          value: _selectedSubject,
          decoration: const InputDecoration(
            border: InputBorder.none,
          ),
          items: ['Science', 'Maths', 'History', 'Art']
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(
                    s,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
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
