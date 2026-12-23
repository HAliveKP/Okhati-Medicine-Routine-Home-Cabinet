import '../models/medicine.dart';

class InventoryEvent {
  const InventoryEvent(
      {required this.action,
      required this.delta,
      required this.before,
      required this.after,
      required this.at});
  final String action;
  final int delta;
  final int before;
  final int after;
  final DateTime? at;
}

abstract interface class InventoryRepository {
  Future<Medicine> restock(String medicineId, int amount, {String? note});
  Future<List<InventoryEvent>> inventoryEvents(String medicineId);
}

abstract interface class MedicineInventoryAuditRepository {
  Future<void> recordInventoryEvent({
    required String medicineId,
    required String action,
    required int delta,
    required int before,
    required int after,
  });
}
