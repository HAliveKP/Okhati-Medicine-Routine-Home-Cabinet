import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../family/data/routine_paths.dart';
import '../../family/domain/models/managed_profile.dart';

import '../../../core/utils/clock.dart';
import '../../history/domain/models/dose_log.dart' as history;
import '../../history/domain/repositories/dose_history_repository.dart';
import '../../reminders/domain/models/dose_log_request.dart';
import '../../reminders/data/firebase_dose_action_repository.dart';
import '../../reminders/domain/repositories/dose_action_repository.dart';
import '../../medicine/domain/models/medicine.dart';
import '../../medicine/domain/repositories/medicine_repository.dart';
import '../domain/models/dose.dart';
import '../domain/repositories/today_repository.dart';

/// Builds today's routine from the signed-in user's medicines and dose logs.
class FirebaseTodayRepository
    implements
        TodayRepository,
        InventoryUpdatingTodayRepository,
        LiveTodayRepository {
  FirebaseTodayRepository({
    required this.clock,
    required this.medicineRepository,
    required this.doseHistoryRepository,
    DoseActionRepository? doseActions,
    FirebaseAuth? auth,
    this.profile,
  })  : auth = auth ?? FirebaseAuth.instance,
        doseActions = doseActions ??
            FirebaseDoseActionRepository(auth: auth, profile: profile);

  final ManagedProfile? profile;
  final Clock clock;
  final MedicineRepository medicineRepository;
  final DoseHistoryRepository doseHistoryRepository;
  final FirebaseAuth auth;
  final DoseActionRepository doseActions;

  @override
  Stream<List<Dose>> watchDoses() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return Stream.value(const <Dose>[]);
    final now = clock.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final root = RoutinePaths(FirebaseFirestore.instance, profile).root(uid);
    final changes = Stream<void>.multi((controller) {
      final logs = root
          .collection('doseLogs')
          .where(
            'scheduledAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart),
          )
          .snapshots()
          .listen((_) => controller.add(null), onError: controller.addError);
      final medicines = root
          .collection('medicines')
          .snapshots()
          .listen((_) => controller.add(null), onError: controller.addError);
      Timer? midnight;
      void scheduleMidnight() {
        final current = clock.now();
        midnight = Timer(
          DateTime(current.year, current.month, current.day + 1)
              .difference(current),
          () {
            controller.add(null);
            scheduleMidnight();
          },
        );
      }

      scheduleMidnight();
      controller.onCancel = () async {
        midnight?.cancel();
        await Future.wait([logs.cancel(), medicines.cancel()]);
      };
    });
    return changes.asyncMap((_) => listDoses());
  }

  @override
  Future<List<Dose>> listDoses() async {
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (profileId == null) return const <Dose>[];

    final DateTime now = clock.now();
    final DateTime dayStart = DateTime(now.year, now.month, now.day);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));
    final List<Medicine> medicines = await medicineRepository.listMedicines();
    final List<history.DoseLog> logs = await doseHistoryRepository.getDoseLogs(
      profileId,
      dayStart,
      dayEnd.subtract(const Duration(microseconds: 1)),
    );
    final Map<String, history.DoseLog> logsByDoseId = <String, history.DoseLog>{
      for (final history.DoseLog log in logs)
        if (log.doseId != null) log.doseId!: log,
    };
    final List<Dose> doses = <Dose>[];

    for (final Medicine medicine in medicines) {
      if (medicine.remindersPaused) continue;
      for (final String time in medicine.reminderTimes) {
        final DateTime? scheduledAt = _scheduledAt(dayStart, time);
        if (scheduledAt == null) continue;
        if (!medicine.isReminderDueAt(scheduledAt)) continue;
        final String doseId = _doseId(dayStart, medicine.id, time);
        final history.DoseLog? log = logsByDoseId[doseId];
        final DateTime? snoozedUntil =
            log?.status == history.DoseStatus.snoozed &&
                    log!.snoozedUntil != null &&
                    log.snoozedUntil!.isAfter(now)
                ? log.snoozedUntil
                : null;
        final DoseStatus status;
        if (log?.status == history.DoseStatus.taken ||
            log?.status == history.DoseStatus.skipped) {
          status = DoseStatus.taken;
        } else if (log?.status == history.DoseStatus.missed) {
          status = DoseStatus.missed;
        } else if ((snoozedUntil ?? scheduledAt).isAfter(now)) {
          status = DoseStatus.upcoming;
        } else {
          status = DoseStatus.due;
        }
        doses.add(
          Dose(
            id: doseId,
            medicineId: medicine.id,
            medicineName: medicine.name,
            strength: medicine.strength,
            doseLabel: _doseLabel(medicine),
            scheduledAt: scheduledAt,
            snoozedUntil: snoozedUntil,
            doseAmount: medicine.doseAmount,
            status: status,
          ),
        );
      }
    }
    doses.sort((a, b) {
      final int timeOrder = (a.snoozedUntil ?? a.scheduledAt)
          .compareTo(b.snoozedUntil ?? b.scheduledAt);
      return timeOrder != 0
          ? timeOrder
          : a.medicineName.compareTo(b.medicineName);
    });
    return doses;
  }

  @override
  Future<bool> markTaken(String doseId, {DateTime? takenAt}) async {
    final List<Dose> doses = await listDoses();
    Dose? dose;
    for (final Dose candidate in doses) {
      if (candidate.id == doseId) {
        dose = candidate;
        break;
      }
    }
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (dose == null || profileId == null || dose.status == DoseStatus.taken) {
      return false;
    }
    final Medicine? medicine =
        await medicineRepository.getMedicine(dose.medicineId);
    if (medicine == null || medicine.quantity < medicine.doseAmount) {
      throw StateError('No stock is available for this dose.');
    }
    return doseActions.recordTaken(
      DoseLogRequest(
        medicineId: dose.medicineId,
        scheduleId: dose.id,
        profileId: profileId,
        scheduledAt: dose.scheduledAt,
        doseAmount: medicine.doseAmount,
        loggedBy: auth.currentUser!.uid,
        takenAt: takenAt,
      ),
    );
  }

  @override
  Future<bool> undoTaken(String doseId) async {
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (profileId == null) return false;
    final List<Dose> doses = await listDoses();
    Dose? dose;
    for (final Dose candidate in doses) {
      if (candidate.id == doseId) {
        dose = candidate;
        break;
      }
    }
    if (dose == null || dose.status != DoseStatus.taken) return false;
    final Medicine? medicine =
        await medicineRepository.getMedicine(dose.medicineId);
    return doseActions.undoTaken(
      DoseLogRequest(
        medicineId: dose.medicineId,
        scheduleId: dose.id,
        profileId: profileId,
        scheduledAt: dose.scheduledAt,
        doseAmount: medicine?.doseAmount ?? 1,
        loggedBy: auth.currentUser!.uid,
      ),
    );
  }

  @override
  Future<void> snooze(String doseId, Duration by) async {
    final String? profileId =
        auth.currentUser == null ? null : profile?.id ?? auth.currentUser!.uid;
    if (profileId == null) throw StateError('Sign in to snooze a dose.');
    final List<Dose> doses = await listDoses();
    Dose? dose;
    for (final Dose candidate in doses) {
      if (candidate.id == doseId) {
        dose = candidate;
        break;
      }
    }
    if (dose == null || dose.status == DoseStatus.taken) return;
    await doseHistoryRepository.snoozeDose(
      profileId: profileId,
      doseId: dose.id,
      medicineId: dose.medicineId,
      medicineName: dose.medicineName,
      medicineStrength: dose.strength,
      scheduledAt: dose.scheduledAt,
      snoozedUntil: clock.now().add(by),
    );
  }

  DateTime? _scheduledAt(DateTime day, String time) {
    final List<String> parts = time.split(':');
    if (parts.length != 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour > 23 ||
        minute > 59 ||
        hour < 0 ||
        minute < 0) {
      return null;
    }
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  String _doseId(DateTime day, String medicineId, String time) =>
      doseScheduleId(
        medicineId,
        DateTime(
          day.year,
          day.month,
          day.day,
          int.parse(time.split(':')[0]),
          int.parse(time.split(':')[1]),
        ),
      );

  String _doseLabel(Medicine medicine) {
    final String? instruction = medicine.doseInstruction?.trim();
    if (instruction != null && instruction.isNotEmpty) return instruction;
    final String form = medicine.form?.trim().toLowerCase() ?? 'dose';
    return '1 $form';
  }
}
