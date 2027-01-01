import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:okhati/features/medicine/data/medicine_photo_service.dart';

void main() {
  test(
      'MedicinePhotoService.validatePhoto accepts valid jpg/png and rejects others',
      () async {
    final dir = Directory.systemTemp;
    final jpg = File('${dir.path}/valid.jpg')
      ..writeAsBytesSync(<int>[0xFF, 0xD8, 0xFF]);
    final png = File('${dir.path}/valid.png')
      ..writeAsBytesSync(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    final txt = File('${dir.path}/notphoto.txt')
      ..writeAsBytesSync(<int>[0x48, 0x69]);
    try {
      expect(MedicinePhotoService.validatePhoto(jpg), isTrue);
      expect(MedicinePhotoService.validatePhoto(png), isTrue);
      expect(MedicinePhotoService.validatePhoto(txt), isFalse);
    } finally {
      await jpg.delete();
      await png.delete();
      await txt.delete();
    }
  });
}
