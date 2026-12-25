import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Runs both bundled recognizers on the captured file on the device.
class PackageTextRecognizer {
  Future<String> recognize(String path) async {
    final image = InputImage.fromFilePath(path);
    final texts = <String>[];
    Object? failure;
    for (final script in [
      TextRecognitionScript.latin,
      TextRecognitionScript.devanagiri,
    ]) {
      final recognizer = TextRecognizer(script: script);
      try {
        final result = await recognizer.processImage(image);
        if (result.text.trim().isNotEmpty) texts.add(result.text);
      } catch (error) {
        failure = error;
      } finally {
        await recognizer.close();
      }
    }
    if (texts.isEmpty && failure != null) throw failure;
    return texts.join('\n');
  }
}
