import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

typedef PhotoUploadProgress = void Function(double progress);

abstract interface class MedicinePhotoStorage {
  Future<String> uploadAndSaveMedicinePhoto({
    required String medicineId,
    required File file,
    PhotoUploadProgress? onProgress,
  });

  Future<void> removeMedicinePhoto({required String medicineId});
}

class MedicinePhotoService implements MedicinePhotoStorage {
  final FirebaseStorage storage;
  final FirebaseFirestore firestore;

  MedicinePhotoService({
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
  })  : storage = storage ?? FirebaseStorage.instance,
        firestore = firestore ?? FirebaseFirestore.instance;

  static const maxPhotoSizeBytes = 5 * 1024 * 1024;

  static bool validatePhoto(File file) {
    final extension = file.path.toLowerCase().split('.').last;
    if (!['jpg', 'jpeg', 'png'].contains(extension)) return false;

    try {
      if (file.lengthSync() > maxPhotoSizeBytes) return false;
      final photoFile = file.openSync();
      late List<int> header;
      try {
        header = photoFile.readSync(8);
      } finally {
        photoFile.closeSync();
      }

      if (extension == 'png') {
        return header.length >= 8 &&
            header[0] == 0x89 &&
            header[1] == 0x50 &&
            header[2] == 0x4E &&
            header[3] == 0x47 &&
            header[4] == 0x0D &&
            header[5] == 0x0A &&
            header[6] == 0x1A &&
            header[7] == 0x0A;
      }

      return header.length >= 3 &&
          header[0] == 0xFF &&
          header[1] == 0xD8 &&
          header[2] == 0xFF;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<String> uploadAndSaveMedicinePhoto({
    required String medicineId,
    required File file,
    PhotoUploadProgress? onProgress,
  }) async {
    if (!validatePhoto(file)) {
      throw ArgumentError('Invalid file type or size exceeds 5MB limit.');
    }

    final medicineRef = firestore.collection('medicines').doc(medicineId);
    final medicineSnapshot = await medicineRef.get();
    if (!medicineSnapshot.exists) {
      throw StateError('Medicine record does not exist.');
    }

    final medicineData = medicineSnapshot.data();
    final previousImageUrl = medicineData?['imageUrl'];
    final extension = file.path.split('.').last.toLowerCase();
    final contentType = extension == 'png' ? 'image/png' : 'image/jpeg';
    final fileName = DateTime.now().microsecondsSinceEpoch;
    final photoRef = storage.ref().child(
          'medicines/$medicineId/photos/$fileName.$extension',
        );
    final uploadTask = photoRef.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );
    final progressSubscription = uploadTask.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    });

    try {
      await uploadTask;
      final downloadUrl = await photoRef.getDownloadURL();
      await medicineRef.update({'imageUrl': downloadUrl});
      onProgress?.call(1);

      if (previousImageUrl is String &&
          previousImageUrl.isNotEmpty &&
          previousImageUrl != downloadUrl) {
        await _deleteIfUnreferenced(previousImageUrl);
      }

      return downloadUrl;
    } catch (_) {
      await _deleteUploadedObject(photoRef);
      rethrow;
    } finally {
      await progressSubscription.cancel();
    }
  }

  Future<void> _deleteUploadedObject(Reference photoRef) async {
    try {
      await photoRef.delete();
    } on FirebaseException {
      return;
    }
  }

  @override
  Future<void> removeMedicinePhoto({required String medicineId}) async {
    final medicineRef = firestore.collection('medicines').doc(medicineId);
    final snapshot = await medicineRef.get();
    final imageUrl = snapshot.data()?['imageUrl'];

    await medicineRef.update({'imageUrl': FieldValue.delete()});

    if (imageUrl is String && imageUrl.isNotEmpty) {
      await _deleteIfUnreferenced(imageUrl);
    }
  }

  Future<void> _deleteIfUnreferenced(String imageUrl) async {
    try {
      final references = await firestore
          .collection('medicines')
          .where('imageUrl', isEqualTo: imageUrl)
          .limit(1)
          .get();
      if (references.docs.isEmpty) {
        await storage.refFromURL(imageUrl).delete();
      }
    } on FirebaseException {
      return;
    } on ArgumentError {
      return;
    }
  }
}
