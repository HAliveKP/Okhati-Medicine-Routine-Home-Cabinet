import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MedicinePhotoService {
  final FirebaseStorage storage;
  final FirebaseFirestore firestore;

  MedicinePhotoService({
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
  })  : storage = storage ?? FirebaseStorage.instance,
        firestore = firestore ?? FirebaseFirestore.instance;

  /// Validates file type (JPEG/PNG) and size (< 5MB)
  bool validatePhoto(File file) {
    final path = file.path.toLowerCase();
    final isSupportedType = path.endsWith('.jpg') || path.endsWith('.jpeg') || path.endsWith('.png');
    if (!isSupportedType) return false;

    final sizeInBytes = file.lengthSync();
    const maxSizeBytes = 5 * 1024 * 1024; // 5MB
    if (sizeInBytes > maxSizeBytes) return false;

    return true;
  }

  /// Uploads photo to Firebase Storage and updates medicine document with imageUrl
  Future<String> uploadAndSaveMedicinePhoto({
    required String medicineId,
    required File file,
  }) async {
    if (!validatePhoto(file)) {
      throw ArgumentError('Invalid file type or size exceeds 5MB limit.');
    }

    final ref = storage.ref().child('medicines/$medicineId/${DateTime.now().millisecondsSinceEpoch}.jpg');
    final uploadTask = await ref.putFile(file);
    final downloadUrl = await uploadTask.ref.getDownloadURL();

    await firestore.collection('medicines').doc(medicineId).update({
      'imageUrl': downloadUrl,
    });

    return downloadUrl;
  }
}
