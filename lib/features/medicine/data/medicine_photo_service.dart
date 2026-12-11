import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

typedef PhotoUploadProgress = void Function(double progress);

abstract interface class MedicinePhotoStorage {
  Future<String> uploadAndSaveMedicinePhoto({
    required String medicineId,
    required File file,
    PhotoUploadProgress? onProgress,
  });

  Future<void> removeMedicinePhoto({required String medicineId});

  /// Copies [source] into the app documents directory under a unique name and
  /// returns the local file. Used so a picked photo survives until save.
  static Future<File> copyToAppStorage(File source) async {
    final directory = await getApplicationDocumentsDirectory();
    final extension = source.path.split('.').last.toLowerCase();
    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final destination = File('${directory.path}/$fileName');
    await source.copy(destination.path);
    return destination;
  }
}

class MedicinePhotoService implements MedicinePhotoStorage {
  final FirebaseStorage storage;
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  /// Local app-storage paths keyed by medicine id, so the local copy can be
  /// removed when the photo is replaced, removed or the medicine is deleted.
  final Map<String, String> _localPaths = <String, String>{};

  MedicinePhotoService({
    FirebaseStorage? storage,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : storage = storage ?? FirebaseStorage.instance,
        firestore = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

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

    final uid = _requireUid();
    final medicineRef = _medicineCollection(uid).doc(medicineId);
    final medicineSnapshot = await medicineRef.get();
    if (!medicineSnapshot.exists) {
      throw StateError('Medicine record does not exist.');
    }

    final medicineData = medicineSnapshot.data();
    final previousImageUrl = medicineData?['imageUrl'];

    // Delete previous local copy if replacing an existing photo.
    await _deleteLocalFile(medicineId);

    // Copy the picked image into app storage under a unique name so it
    // persists until save and can be removed on replace/remove/delete.
    final localFile = await MedicinePhotoStorage.copyToAppStorage(file);
    _localPaths[medicineId] = localFile.path;

    final extension = localFile.path.split('.').last.toLowerCase();
    final contentType = extension == 'png' ? 'image/png' : 'image/jpeg';
    final fileName = DateTime.now().microsecondsSinceEpoch;
    final photoRef = storage.ref().child(
          'users/$uid/medicines/$medicineId/photos/$fileName.$extension',
        );
    final uploadTask = photoRef.putFile(
      localFile,
      SettableMetadata(contentType: contentType),
    );
    final progressSubscription = uploadTask.snapshotEvents.listen(
      (snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
        }
      },
      onError: (Object error, StackTrace stackTrace) {},
    );

    try {
      await uploadTask;
      final downloadUrl = await photoRef.getDownloadURL();
      await medicineRef.update({'imageUrl': downloadUrl});
      onProgress?.call(1);

      if (previousImageUrl is String &&
          previousImageUrl.isNotEmpty &&
          previousImageUrl != downloadUrl) {
        await _deleteIfUnreferenced(uid, previousImageUrl);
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

  Future<void> _deleteLocalFile(String medicineId) async {
    final path = _localPaths.remove(medicineId);
    if (path == null || path.isEmpty) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      return;
    }
  }

  @override
  Future<void> removeMedicinePhoto({required String medicineId}) async {
    final uid = _requireUid();
    final medicineRef = _medicineCollection(uid).doc(medicineId);
    final snapshot = await medicineRef.get();
    final imageUrl = snapshot.data()?['imageUrl'];

    await medicineRef.update({'imageUrl': FieldValue.delete()});
    await _deleteLocalFile(medicineId);

    if (imageUrl is String && imageUrl.isNotEmpty) {
      await _deleteIfUnreferenced(uid, imageUrl);
    }
  }

  CollectionReference<Map<String, dynamic>> _medicineCollection(String uid) =>
      firestore.collection('users').doc(uid).collection('medicines');

  String _requireUid() =>
      auth.currentUser?.uid ??
      (throw StateError('Sign in to manage medicine photos.'));

  Future<void> _deleteIfUnreferenced(String uid, String imageUrl) async {
    try {
      final references = await _medicineCollection(uid)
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
