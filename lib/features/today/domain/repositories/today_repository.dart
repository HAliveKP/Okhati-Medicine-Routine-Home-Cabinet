import '../models/dose.dart';

/// Abstract Today repository. The ViewModel depends only on this.
abstract class TodayRepository {
  Future<List<Dose>> listDoses();

  /// Returns true only if this dose was newly logged as taken.
  Future<bool> markTaken(String doseId);
  Future<void> snooze(String doseId, Duration by);
}

/// Firebase performs the dose log and stock mutation in one transaction.
abstract interface class AtomicDoseInventoryRepository {}

abstract interface class UndoDoseRepository {
  Future<bool> undoTaken(String doseId);
}
