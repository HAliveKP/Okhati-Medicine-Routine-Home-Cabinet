import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/utils/clock.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import '../../domain/repositories/medicine_repository.dart';

class MedicineEntryState {
  const MedicineEntryState({
    this.name = '',
    this.strength = '',
    this.quantity = '30',
    this.form = 'Tablet',
    this.doseInstruction = '',
    this.alertAt = '10',
    this.notes = '',
    this.expiryDate,
    this.conditionTags = const <String>[],
    this.conditionTag,
    this.photoUrl,
    this.reminderTimes = const <String>['08:00', '13:00', '20:00'],
    this.days = const <int>{0, 1, 2, 3, 4, 5, 6},
    this.doseAmount = 1,
    this.alarmEnabled = true,
    this.isSaving = false,
    this.error = false,
    this.isLoading = false,
    this.editingMedicineId,
  });

  final String name;
  final String strength;
  final String quantity;
  final String form;
  final String doseInstruction;
  final String alertAt;
  final String notes;
  final String? editingMedicineId;
  final DateTime? expiryDate;
  final List<String> conditionTags;
  final String? conditionTag;
  final String? photoUrl;
  final List<String> reminderTimes;
  final Set<int> days;
  final int doseAmount;
  final bool alarmEnabled;
  final bool isSaving;
  final bool error;
  final bool isLoading;

  MedicineEntryState copyWith({
    String? name,
    String? strength,
    String? quantity,
    String? form,
    String? doseInstruction,
    String? alertAt,
    String? notes,
    String? editingMedicineId,
    bool clearEditingMedicineId = false,
    DateTime? expiryDate,
    List<String>? conditionTags,
    String? conditionTag,
    bool clearConditionTag = false,
    String? photoUrl,
    bool clearPhotoUrl = false,
    List<String>? reminderTimes,
    Set<int>? days,
    int? doseAmount,
    bool? alarmEnabled,
    bool? isSaving,
    bool? error,
    bool? isLoading,
  }) =>
      MedicineEntryState(
        name: name ?? this.name,
        strength: strength ?? this.strength,
        quantity: quantity ?? this.quantity,
        form: form ?? this.form,
        doseInstruction: doseInstruction ?? this.doseInstruction,
        alertAt: alertAt ?? this.alertAt,
        notes: notes ?? this.notes,
        editingMedicineId: clearEditingMedicineId
            ? null
            : editingMedicineId ?? this.editingMedicineId,
        expiryDate: expiryDate ?? this.expiryDate,
        conditionTags: conditionTags ?? this.conditionTags,
        conditionTag: clearConditionTag
            ? null
            : conditionTag ?? this.conditionTag,
        photoUrl: clearPhotoUrl ? null : photoUrl ?? this.photoUrl,
        reminderTimes: reminderTimes ?? this.reminderTimes,
        days: days ?? this.days,
        doseAmount: doseAmount ?? this.doseAmount,
        alarmEnabled: alarmEnabled ?? this.alarmEnabled,
        isSaving: isSaving ?? this.isSaving,
        error: error ?? this.error,
        isLoading: isLoading ?? this.isLoading,
      );
}

class MedicineEntryViewModel extends StateNotifier<MedicineEntryState> {
  MedicineEntryViewModel(this._repository, this._clock)
      : super(const MedicineEntryState());

  final MedicineRepository _repository;
  final Clock _clock;
  Medicine? _editingMedicine;

  void setName(String value) =>
      state = state.copyWith(name: value, error: false);
  void setStrength(String value) => state = state.copyWith(strength: value);
  void setQuantity(String value) => state = state.copyWith(quantity: value);
  void toggleConditionTag(String value) {
    final List<String> tags = List<String>.of(state.conditionTags);
    if (!tags.remove(value)) tags.add(value);
    state = state.copyWith(conditionTags: tags);
  }

  void setForm(String value) => state = state.copyWith(form: value);
  void setDoseInstruction(String value) =>
      state = state.copyWith(doseInstruction: value);
  void setAlertAt(String value) => state = state.copyWith(alertAt: value);
  void setNotes(String value) => state = state.copyWith(notes: value);
  void setConditionTag(String? value) => state = state.copyWith(
        conditionTag: value,
        clearConditionTag: value == null,
        conditionTags: value == null || value.isEmpty
            ? const <String>[]
            : <String>[value],
      );

  void setPhotoUrl(String value) {
    _editingMedicine = _editingMedicine?.copyWith(imageUrl: value);
    state = state.copyWith(photoUrl: value);
  }

  void removePhotoUrl() {
    _editingMedicine = _editingMedicine?.copyWith(clearImageUrl: true);
    state = state.copyWith(clearPhotoUrl: true);
  }

  void prepareScanDraft() => state = state.copyWith(
        name: 'Amoxicillin',
        strength: '500 mg',
        quantity: '',
        expiryDate: DateTime(2027, 1),
        error: false,
      );

  void setExpiryDate(DateTime value) =>
      state = state.copyWith(expiryDate: value);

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
    if (state.reminderTimes.length >= 6) return;
    if (state.reminderTimes.contains(time)) return;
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
      state = MedicineEntryState(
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
        editingMedicineId: medicine.id,
      );
    } catch (_) {
      _editingMedicine = null;
      state = MedicineEntryState(error: true, editingMedicineId: medicineId);
    }
  }

  void resetForAdd() {
    _editingMedicine = null;
    state = const MedicineEntryState();
  }

  Future<Medicine?> findPotentialDuplicate() async {
    if (state.name.trim().isEmpty) return null;
    final List<Medicine> matches =
        _repository is SimilarMedicineSearchRepository
            ? await (_repository as SimilarMedicineSearchRepository)
                .findSimilarMedicines(
                name: state.name.trim(),
                strength: state.strength.trim(),
              )
            : await _repository.listMedicines(filter: state.name.trim());
    for (final Medicine match in matches) {
      if (match.id == state.editingMedicineId) continue;
      return match;
    }
    return null;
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
        state.isSaving) {
      state = state.copyWith(error: true);
      return false;
    }
    state = state.copyWith(isSaving: true, error: false);
    try {
      final DateTime now = _clock.now();
      final Medicine? original = _editingMedicine;
      final Medicine medicine = original == null
          ? Medicine(
              id: 'medicine-${now.microsecondsSinceEpoch}',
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
              notes: _nullableTrimmed(state.notes),
            )
          : original.copyWith(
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
              conditionTag: state.conditionTags.isEmpty
                  ? null
                  : state.conditionTags.first,
              clearConditionTag: state.conditionTags.isEmpty,
              conditionTags: state.conditionTags,
              form: state.form,
              doseInstruction: _nullableTrimmed(state.doseInstruction),
              clearDoseInstruction: state.doseInstruction.trim().isEmpty,
              alertAt: alertAt,
              reminderTimes: state.reminderTimes,
              notes: _nullableTrimmed(state.notes),
              clearNotes: state.notes.trim().isEmpty,
            );
      if (original == null) {
        await _repository.addMedicine(medicine);
        _editingMedicine = null;
        state = const MedicineEntryState();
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
}

String? _nullableTrimmed(String value) =>
    value.trim().isEmpty ? null : value.trim();

final medicineEntryViewModelProvider =
    StateNotifierProvider<MedicineEntryViewModel, MedicineEntryState>(
  (ref) => MedicineEntryViewModel(
    ref.watch(medicineRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
