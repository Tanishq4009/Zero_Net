import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class FileService {
  // --- SYSTEM LOG HELPER ---
  static void _log(String msg) => print("[SYS_LOG]: $msg");
  static void _error(String msg) =>
      print("[CRITICAL_ERROR]: $msg");

  // Main function to pick and save data nodes locally
  static Future<File?> pickAndSaveFile(
    FileType type,
  ) async {
    try {
      FilePickerResult? result;

      // --- SECURE FILTERING PROTOCOL ---
      if (type == FileType.custom) {
        // PDF filtering mode active
        result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          allowMultiple: false,
        );
      } else if (type == FileType.video) {
        // Video encryption/stream mode active
        result = await FilePicker.platform.pickFiles(
          type: FileType.video,
          allowMultiple: false,
        );
      } else {
        // Default data acquisition
        result = await FilePicker.platform.pickFiles(
          type: type,
        );
      }

      // If user aborts the protocol
      if (result == null ||
          result.files.single.path == null) {
        _log("Protocol Aborted: No file selected by user.");
        return null;
      }

      File pickedFile = File(result.files.single.path!);

      // --- INTERNAL STORAGE ARCHIVING ---
      // 1. Locate app's secure internal vault
      final directory =
          await getApplicationDocumentsDirectory();

      // 2. Extract original data label
      String fileName = p.basename(pickedFile.path);

      // 3. Generate unique system timestamp (Prevent Overwrite)
      String timestamp = DateTime.now()
          .millisecondsSinceEpoch
          .toString();
      String savedPath =
          '${directory.path}/${timestamp}_$fileName';

      // 4. Move data from temporary cache to permanent internal storage
      File savedFile = await pickedFile.copy(savedPath);

      _log("Data Node Initialized: $savedPath");
      return savedFile;
    } catch (e) {
      _error("FileService breach: $e");
      return null;
    }
  }

  // Helper: Extract label from path string
  static String getFileName(String filePath) {
    return p.basename(filePath);
  }

  // Protocol: Purge file from local archive
  static Future<void> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        _log(
          "Node Purged: Data removed from internal vault.",
        );
      }
    } catch (e) {
      _error(
        "Purge Failed: Could not delete data node - $e",
      );
    }
  }
}
