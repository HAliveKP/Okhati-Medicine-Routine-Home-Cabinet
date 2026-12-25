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
    this.courseStartDate,
    this.courseEndDate,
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
    this.hasScanDraft = false,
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
  final DateTime? courseStartDate;
  final DateTime? courseEndDate;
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
  final bool hasScanDraft;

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
    DateTime? courseStartDate,
    DateTime? courseEndDate,
    bool clearCourseEndDate = false,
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
    bool? hasScanDraft,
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
        courseStartDate: courseStartDate ?? this.courseStartDate,
        courseEndDate:
            clearCourseEndDate ? null : courseEndDate ?? this.courseEndDate,
        conditionTags: conditionTags ?? this.conditionTags,
        conditionTag:
            clearConditionTag ? null : conditionTag ?? this.conditionTag,
        photoUrl: clearPhotoUrl ? null : photoUrl ?? this.photoUrl,
        reminderTimes: reminderTimes ?? this.reminderTimes,
        days: days ?? this.days,
        doseAmount: doseAmount ?? this.doseAmount,
        alarmEnabled: alarmEnabled ?? this.alarmEnabled,
        isSaving: isSaving ?? this.isSaving,
        error: error ?? this.error,
        isLoading: isLoading ?? this.isLoading,
        hasScanDraft: hasScanDraft ?? this.hasScanDraft,
      );
}
