import '../models/medicine.dart';

/// Abstract medicine repository. ViewModels depend only on this abstraction.
abstract class MedicineRepository {
  Future<List<Medicine>> listMedicines({String? filter});
  Future<Medicine?> getMedicine(String id);
  Future<void> markTaken(String id);
  Future<void> addMedicine(Medicine medicine);
  Future<void> updateMedicine(Medicine medicine);
  Future<void> deleteMedicine(String id);
  Stream<List<Medicine>> watchMedicines();
}

extension MedicineDuplicateLookup on MedicineRepository {
  Future<Medicine?> findPotentialDuplicate({
    required String name,
    required String strength,
  }) async {
    if (name.trim().isEmpty) return null;
    final List<Medicine> matches = this is SimilarMedicineSearchRepository
        ? await (this as SimilarMedicineSearchRepository).findSimilarMedicines(
            name: name.trim(),
            strength: strength.trim(),
          )
        : await listMedicines(filter: name.trim());
    return matches.isEmpty ? null : matches.first;
  }
}

abstract interface class SimilarMedicineSearchRepository {
  Future<List<Medicine>> findSimilarMedicines({
    required String name,
    required String strength,
  });
}
