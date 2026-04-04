import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class FileService {
  // Main function to pick and save files locally
  static Future<File?> pickAndSaveFile(
    FileType type,
  ) async {
    try {
      FilePickerResult? result;

      // --- STRICT FILTERING LOGIC ---
      if (type == FileType.custom) {
        // Sirf PDF dikhane ke liye
        result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: [
            'pdf',
          ], //  Sirf PDF files enable hongi
          allowMultiple: false,
        );
      } else if (type == FileType.video) {
        // Sirf Videos dikhane ke liye
        result = await FilePicker.platform.pickFiles(
          type: FileType
              .video, //  Android/iOS automatically images/pdf hide kar denge
          allowMultiple: false,
        );
      } else {
        // Default case (agar koi aur type ho)
        result = await FilePicker.platform.pickFiles(
          type: type,
        );
      }

      // Agar user ne bina select kiye back kar diya
      if (result == null ||
          result.files.single.path == null) {
        print(" No file selected by user.");
        return null;
      }

      File pickedFile = File(result.files.single.path!);

      // --- SAVING LOGIC ---
      // 1. App ki internal "Documents" directory dhoondo
      final directory =
          await getApplicationDocumentsDirectory();

      // 2. Filename nikaalo (e.g. "chapter1.mp4")
      String fileName = p.basename(pickedFile.path);

      // 3. Unique naam banao (Timestamp + Original Name)
      // Isse agar same naam ki file dubara upload ho toh overwrite nahi hogi
      String timestamp = DateTime.now()
          .millisecondsSinceEpoch
          .toString();
      String savedPath =
          '${directory.path}/${timestamp}_$fileName';

      // 4. File ko Copy karo Temporary se Permanent Internal Storage mein
      File savedFile = await pickedFile.copy(savedPath);

      print(
        "✅ File Successfully Saved Internally: $savedPath",
      );
      return savedFile;
    } catch (e) {
      print(" Error in FileService: $e");
      return null;
    }
  }

  // Helper function: Kisi bhi path se file ka naam nikalne ke liye
  static String getFileName(String filePath) {
    return p.basename(filePath);
  }

  // Helper function: Agar file delete karni ho (Storage saaf rakhne ke liye)
  static Future<void> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        print(" File deleted from storage.");
      }
    } catch (e) {
      print(" Could not delete file: $e");
    }
  }
}
