import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/clock.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import '../../domain/medicine_package_parser.dart';
import '../../domain/repositories/medicine_repository.dart';
import 'medicine_entry_state.dart';

export 'medicine_entry_state.dart';

class MedicineEntryViewModel extends StateNotifier<MedicineEntryState> {
  MedicineEntryViewModel(this._repository, Clock clock)
      : _clock = clock,
        super(MedicineEntryState(courseStartDate: clock.now()));

  final MedicineRepository _repository;
  final Clock _clock;
  Medicine? _editingMedicine;

  void setName(String value) =>
      state = state.copyWith(name: value, error: false);
  void setStrength(String value) => state = state.copyWith(strength: value);
  void setQuantity(String value) => state = state.copyWith(quantity: value);
  void setForm(String value) => state = state.copyWith(form: value);
  void setDoseInstruction(String value) =>
      state = state.copyWith(doseInstruction: value);
  void setAlertAt(String value) => state = state.copyWith(alertAt: value);
  void setNotes(String value) => state = state.copyWith(notes: value);
  void setExpiryDate(DateTime value) =>
      state = state.copyWith(expiryDate: value);

  void toggleConditionTag(String value) {
    final List<String> tags = List<String>.of(state.conditionTags);
    if (!tags.remove(value)) tags.add(value);
    state = state.copyWith(conditionTags: tags);
  }

  void setConditionTag(String? value) => state = state.copyWith(
        conditionTag: value,
        clearConditionTag: value == null,
        conditionTags:
            value == null || value.isEmpty ? const <String>[] : <String>[value],
      );

  void setPhotoUrl(String value) {
    _editingMedicine = _editingMedicine?.copyWith(imageUrl: value);
    state = state.copyWith(photoUrl: value);
  }

  void removePhotoUrl() {
    _editingMedicine = _editingMedicine?.copyWith(clearImageUrl: true);
    state = state.copyWith(clearPhotoUrl: true);
  }

  /// Replaces the add form with an unsaved draft from the scanner.
  void applyScanDraft(MedicinePackageDraft draft) {
    _editingMedicine = null;
    state = MedicineEntryState(
      name: draft.name,
      strength: draft.strength,
      form: draft.form,
      quantity: draft.quantity,
      expiryDate: draft.expiry,
      courseStartDate: _clock.now(),
      hasScanDraft: true,
    );
  }

  void toggleDay(int day) {
    final Set<int> days = Set<int>.of(state.days);
    if (!days.add(day)) days.remove(day);
    state = state.copyWith(days: days);
  }

  void setDoseAmount(int value) =>
      state = state.copyWith(doseAmount: value.clamp(1, 20));
  void setAlarmEnabled(bool value) =>
      state = state.copyWith(alarmEnabled: value);

  void addReminderTime(String time) {
    if (state.reminderTimes.length >= 6 || state.reminderTimes.contains(time)) {
      return;
    }
    state = state.copyWith(
      reminderTimes: <String>[...state.reminderTimes, time]..sort(),
    );
  }

  void removeReminderTime(String time) => state = state.copyWith(
        reminderTimes:
            state.reminderTimes.where((item) => item != time).toList(),
      );

  void setReminderTimes(List<String> times) =>
      state = state.copyWith(reminderTimes: List<String>.of(times)..sort());

  void setCourseStartDate(DateTime value) {
    final DateTime? end = state.courseEndDate;
    final bool clearEnd =
        end != null && _dayOnly(end).isBefore(_dayOnly(value));
    state =
        state.copyWith(courseStartDate: value, clearCourseEndDate: clearEnd);
  }

  void setCourseEndDate(DateTime? value) => state = state.copyWith(
        courseEndDate: value,
        clearCourseEndDate: value == null,
      );

  Future<void> loadForEdit(String medicineId) async {
    state = const MedicineEntryState(isLoading: true);
    try {
      final Medicine? medicine = await _repository.getMedicine(medicineId);
      if (medicine == null) {
        _editingMedicine = null;
        state = MedicineEntryState(error: true, editingMedicineId: medicineId);
        return;
      }
      _editingMedicine = medicine;
      state = _stateFromMedicine(medicine);
    } catch (_) {
      _editingMedicine = null;
      state = MedicineEntryState(error: true, editingMedicineId: medicineId);
    }
  }

  MedicineEntryState _stateFromMedicine(Medicine medicine) =>
      MedicineEntryState(
        name: medicine.name,
        strength: medicine.strength,
        quantity: medicine.quantity.toString(),
        form: medicine.form ?? 'Tablet',
        doseInstruction: medicine.doseInstruction ?? '',
        alertAt: medicine.alertAt.toString(),
        notes: medicine.notes ?? '',
        expiryDate: medicine.expiryDate,
        conditionTags: medicine.allConditionTags,
        conditionTag: medicine.conditionTag,
        photoUrl: medicine.imageUrl,
        reminderTimes: medicine.reminderTimes,
        days: medicine.reminderDays,
        doseAmount: medicine.doseAmount,
        alarmEnabled: medicine.alarmEnabled,
        courseStartDate: medicine.courseStartDate ?? _clock.now(),
        courseEndDate: medicine.courseEndDate,
        editingMedicineId: medicine.id,
      );

  void loadSchedule(Medicine medicine) => state = state.copyWith(
        reminderTimes: medicine.reminderTimes,
        days: medicine.reminderDays,
        doseAmount: medicine.doseAmount,
        alarmEnabled: medicine.alarmEnabled,
        courseStartDate: medicine.courseStartDate ?? _clock.now(),
        courseEndDate: medicine.courseEndDate,
        clearCourseEndDate: medicine.courseEndDate == null,
      );

  Medicine withCurrentSchedule(Medicine medicine) => medicine.copyWith(
        reminderTimes: state.reminderTimes,
        reminderDays: Set<int>.unmodifiable(state.days),
        doseAmount: state.doseAmount,
        alarmEnabled: state.alarmEnabled,
        courseStartDate: state.courseStartDate,
        courseEndDate: state.courseEndDate,
        clearCourseEndDate: state.courseEndDate == null,
      );

  void resetForAdd() {
    _editingMedicine = null;
    state = MedicineEntryState(courseStartDate: _clock.now());
  }

  Future<Medicine?> findPotentialDuplicate() async {
    final Medicine? match = await _repository.findPotentialDuplicate(
      name: state.name,
      strength: state.strength,
    );
    return match?.id == state.editingMedicineId ? null : match;
  }

  Future<bool> save() async {
    final int? quantity = int.tryParse(state.quantity.trim());
    final int? alertAt = int.tryParse(state.alertAt.trim());
    final DateTime? expiry = state.expiryDate;
    if (state.name.trim().isEmpty ||
        state.strength.trim().isEmpty ||
        quantity == null ||
        quantity < 0 ||
        alertAt == null ||
        alertAt < 0 ||
        expiry == null ||
        (state.hasScanDraft && state.form.trim().isEmpty) ||
        state.isSaving) {
      state = state.copyWith(error: true);
      return false;
    }
    state = state.copyWith(isSaving: true, error: false);
    try {
      final DateTime now = _clock.now();
      final Medicine medicine = _buildMedicine(
        now: now,
        quantity: quantity,
        alertAt: alertAt,
        expiry: expiry,
      );
      if (_editingMedicine == null) {
        await _repository.addMedicine(medicine);
        resetForAdd();
      } else {
        await _repository.updateMedicine(medicine);
        _editingMedicine = medicine;
        state = state.copyWith(isSaving: false, error: false);
      }
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, error: true);
      return false;
    }
  }

  Medicine _buildMedicine({
    required DateTime now,
    required int quantity,
    required int alertAt,
    required DateTime expiry,
  }) {
    final Medicine? original = _editingMedicine;
    final Medicine values = Medicine(
      id: original?.id ?? 'medicine-${now.microsecondsSinceEpoch}',
      name: state.name.trim(),
      strength: state.strength.trim(),
      quantity: quantity,
      expiryDate: expiry,
      status: statusFor(
        quantity: quantity,
        expiryDate: expiry,
        now: now,
        alertAt: alertAt,
      ),
      conditionTag: state.conditionTags.isNotEmpty
          ? state.conditionTags.first
          : state.conditionTag,
      conditionTags: state.conditionTags,
      form: state.form,
      doseInstruction: _nullableTrimmed(state.doseInstruction),
      alertAt: alertAt,
      reminderTimes: state.reminderTimes,
      reminderDays: Set<int>.unmodifiable(state.days),
      doseAmount: state.doseAmount,
      alarmEnabled: state.alarmEnabled,
      courseStartDate: state.courseStartDate,
      courseEndDate: state.courseEndDate,
      notes: _nullableTrimmed(state.notes),
      imageUrl: state.photoUrl,
    );
    return original == null
        ? values
        : original.copyWith(
            id: values.id,
            name: values.name,
            strength: values.strength,
            quantity: values.quantity,
            expiryDate: values.expiryDate,
            status: values.status,
            conditionTag: values.conditionTag,
            clearConditionTag: values.conditionTag == null,
            conditionTags: values.conditionTags,
            form: values.form,
            doseInstruction: values.doseInstruction,
            clearDoseInstruction: values.doseInstruction == null,
            alertAt: values.alertAt,
            reminderTimes: values.reminderTimes,
            reminderDays: values.reminderDays,
            doseAmount: values.doseAmount,
            alarmEnabled: values.alarmEnabled,
            courseStartDate: values.courseStartDate,
            courseEndDate: values.courseEndDate,
            clearCourseEndDate: values.courseEndDate == null,
            notes: values.notes,
            clearNotes: values.notes == null,
            imageUrl: values.imageUrl,
            clearImageUrl: values.imageUrl == null,
          );
  }
}

String? _nullableTrimmed(String value) =>
    value.trim().isEmpty ? null : value.trim();

DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
