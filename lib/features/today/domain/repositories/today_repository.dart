import '../models/dose.dart';

/// Abstract Today repository. The ViewModel depends only on this.
abstract class TodayRepository {
  Future<List<Dose>> listDoses();

  /// Returns true only if this dose was newly logged as taken.
  Future<bool> markTaken(String doseId, {DateTime? takenAt});

  /// Returns true only if a taken dose was successfully reversed.
  Future<bool> undoTaken(String doseId);
  Future<void> snooze(String doseId, Duration by);
}

/// Marks repositories that atomically update the dose log and stock ledger.
abstract interface class InventoryUpdatingTodayRepository {}

/// Optional live updates for repositories backed by a remote routine.
abstract interface class LiveTodayRepository {
  Stream<List<Dose>> watchDoses();
}
