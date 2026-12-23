import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/reminders/data/in_memory_dose_action_repository.dart';
import 'package:okhati/features/reminders/domain/models/dose_log_request.dart';
import 'package:okhati/features/reminders/domain/stock_quantity.dart';

void main() {
  final DoseLogRequest request = DoseLogRequest(
    medicineId: 'medicine-1',
    scheduleId: 'schedule-1',
    profileId: 'profile-1',
    scheduledAt: DateTime.utc(2026, 11, 25, 8),
    doseAmount: 2,
    loggedBy: 'profile-1',
  );

  test('stock decrease floors at zero', () {
    expect(quantityAfterDose(currentQuantity: 1, doseAmount: 2), 0);
    expect(quantityAfterDose(currentQuantity: 8, doseAmount: 2), 6);
  });

  test('duplicate scheduled dose does not append or decrease twice', () async {
    final InMemoryDoseActionRepository repository =
        InMemoryDoseActionRepository(
            quantities: <String, int>{'medicine-1': 5});
    expect(await repository.recordTaken(request), isTrue);
    expect(await repository.recordTaken(request), isFalse);
    expect(repository.quantities['medicine-1'], 3);
    expect(repository.doseLogs, hasLength(1));
  });

  test('dose requests retain scheduled and custom actual times separately',
      () async {
    final InMemoryDoseActionRepository repository =
        InMemoryDoseActionRepository(
            quantities: <String, int>{'medicine-1': 5});
    final DateTime actualAt = DateTime(2026, 11, 25, 9, 42);
    final DoseLogRequest customRequest = DoseLogRequest(
      medicineId: request.medicineId,
      scheduleId: request.scheduleId,
      profileId: request.profileId,
      scheduledAt: request.scheduledAt,
      doseAmount: request.doseAmount,
      loggedBy: request.loggedBy,
      takenAt: actualAt,
    );
    expect(await repository.recordTaken(customRequest), isTrue);
    final Map<String, Object?> log = repository.doseLogs.values.single;
    expect(log['scheduledAt'], request.scheduledAt);
    expect(log['actualAt'], actualAt);
    expect(log['scheduledAt'], isNot(actualAt));
  });

  test('Undo restores stock exactly once and allows a later retry', () async {
    final InMemoryDoseActionRepository repository =
        InMemoryDoseActionRepository(
            quantities: <String, int>{'medicine-1': 5});
    final DoseLogRequest request = DoseLogRequest(
      medicineId: 'medicine-1',
      scheduleId: 'dose-1',
      profileId: 'profile-1',
      scheduledAt: DateTime(2026, 11, 22, 13),
      doseAmount: 2,
      loggedBy: 'profile-1',
    );

    expect(await repository.recordTaken(request), isTrue);
    expect(repository.quantities['medicine-1'], 3);
    expect(await repository.undoTaken(request), isTrue);
    expect(repository.quantities['medicine-1'], 5);
    expect(await repository.undoTaken(request), isFalse);
    expect(repository.quantities['medicine-1'], 5);
    expect(await repository.recordTaken(request), isTrue);
    expect(repository.quantities['medicine-1'], 3);
  });
}
