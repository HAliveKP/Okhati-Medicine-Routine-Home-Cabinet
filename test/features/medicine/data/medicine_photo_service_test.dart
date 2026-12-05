import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/medicine/data/medicine_photo_service.dart';

void _writePng(File file, int size) {
  final bytes = List<int>.filled(size, 0);
  bytes.setRange(0, 8, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  file.writeAsBytesSync(bytes);
}

void _writeJpeg(File file, int size) {
  final bytes = List<int>.filled(size, 0);
  bytes.setRange(0, 3, const [0xFF, 0xD8, 0xFF]);
  file.writeAsBytesSync(bytes);
}

void main() {
  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('medicine-photo-');
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  test('accepts JPG, JPEG, and PNG files up to 5 MB', () {
    for (final extension in ['jpg', 'jpeg', 'png']) {
      final file = File.fromUri(
        tempDirectory.uri.resolve('photo.$extension'),
      );
      if (extension == 'png') {
        _writePng(file, MedicinePhotoService.maxPhotoSizeBytes);
      } else {
        _writeJpeg(file, MedicinePhotoService.maxPhotoSizeBytes);
      }

      expect(
        MedicinePhotoService.validatePhoto(file),
        isTrue,
      );
    }
  });

  test('rejects unsupported file extensions', () {
    final file = File.fromUri(tempDirectory.uri.resolve('photo.gif'));
    file.writeAsBytesSync([0x47, 0x49, 0x46, 0x38]);

    expect(
      MedicinePhotoService.validatePhoto(file),
      isFalse,
    );
  });

  test('rejects image signatures that do not match the extension', () {
    final file = File.fromUri(tempDirectory.uri.resolve('photo.png'));
    _writeJpeg(file, 8);

    expect(
      MedicinePhotoService.validatePhoto(file),
      isFalse,
    );
  });

  test('rejects images larger than 5 MB', () {
    final file = File.fromUri(tempDirectory.uri.resolve('oversize.jpg'));
    _writeJpeg(file, MedicinePhotoService.maxPhotoSizeBytes + 1);

    expect(
      MedicinePhotoService.validatePhoto(file),
      isFalse,
    );
  });

  test('rejects files that no longer exist', () {
    final file = File.fromUri(tempDirectory.uri.resolve('missing.png'));

    expect(
      MedicinePhotoService.validatePhoto(file),
      isFalse,
    );
  });
}
