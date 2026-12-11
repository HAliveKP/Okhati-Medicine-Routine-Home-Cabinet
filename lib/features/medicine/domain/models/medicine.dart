import './medicine_status.dart';
import '../../../../core/utils/clock.dart';

/// Immutable medicine model. Changes only through copyWith.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.strength,
    required this.quantity,
    required this.expiryDate,
    required this.status,
    this.conditionTag,
    this.conditionTags = const <String>[],
    this.imageAsset,
    this.imageUrl,
    this.notes,
    this.remindersPaused = false,
    this.resumeAt,
    this.pausedAt,
    this.form,
    this.doseInstruction,
    this.alertAt = 10,
    this.reminderTimes = const <String>[],
    this.reminderDays = const <int>{0, 1, 2, 3, 4, 5, 6},
    this.doseAmount = 1,
    this.alarmEnabled = true,
    this.courseStartDate,
    this.courseEndDate,
    this.remindersPaused = false,
    this.remindersResumeAt,
    this.takenLast7Days = 0,
    this.missedLast7Days = 0,
  });

  final String id;
  final String name;
  final String strength;
  final int quantity;
  final DateTime expiryDate;
  final MedicineStatus status;
  final String? conditionTag;
  final List<String> conditionTags;
  List<String> get allConditionTags => conditionTags.isNotEmpty
      ? conditionTags
      : (conditionTag == null || conditionTag!.isEmpty
          ? const []
          : [conditionTag!]);
  final String? imageAsset;
  final String? imageUrl;

  /// User supplied reminder or storage notes. Never generated advice.
  final String? notes;

  /// Whether reminder delivery is paused for this medicine.
  final bool remindersPaused;

  /// Optional date on which reminders may resume.
  final DateTime? resumeAt;
  final DateTime? pausedAt;

  bool remindersPausedAt(DateTime dateTime) {
    if (!remindersPaused) return false;
    final DateTime? paused = pausedAt;
    if (paused != null && dateTime.isBefore(paused)) return false;
    final DateTime? resume = resumeAt;
    if (resume == null) return true;
    return dateTime.isBefore(DateTime(resume.year, resume.month, resume.day));
  }

  bool shouldMarkMissedAt(DateTime scheduledAt) =>
      !remindersPausedAt(scheduledAt);

  /// "Tablet", "Capsule", "Syrup", "Inhaler" — shown on the details screen.
  final String? form;

  /// Label text copied from the package, never generated advice.
  final String? doseInstruction;

  /// Low-stock threshold shown as "Alert at".
  final int alertAt;

  /// Reminder times in HH:mm order.
  final List<String> reminderTimes;
  final Set<int> reminderDays;
  final int doseAmount;
  final bool alarmEnabled;
  final DateTime? courseStartDate;
  final DateTime? courseEndDate;
  final bool remindersPaused;
  final DateTime? remindersResumeAt;

  /// Mock schedule matching for a local date/time; it does not post an OS alert.
  bool isReminderDueAt(DateTime dateTime) {
    final String time = '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
    return isScheduleActiveAt(dateTime) &&
        reminderDays.contains(dateTime.weekday - 1) &&
        reminderTimes.contains(time);
  }

  bool isScheduleActiveAt(DateTime dateTime) {
    if (reminderDays.isEmpty || reminderTimes.isEmpty) return false;
    final DateTime day = _dayOnly(dateTime);
    final DateTime? start =
        courseStartDate == null ? null : _dayOnly(courseStartDate!);
    if (start != null && day.isBefore(start)) return false;
    if (isCourseEndedAt(dateTime)) return false;
    return true;
  }

  bool isCourseEndedAt(DateTime dateTime) {
    final DateTime? end =
        courseEndDate == null ? null : _dayOnly(courseEndDate!);
    return end != null && _dayOnly(dateTime).isAfter(end);
  }

  /// Mock adherence numbers for the "Last 7 days" row.
  final int takenLast7Days;
  final int missedLast7Days;

  Medicine copyWith({
    String? id,
    String? name,
    String? strength,
    int? quantity,
    DateTime? expiryDate,
    MedicineStatus? status,
    String? conditionTag,
    List<String>? conditionTags,
    bool clearConditionTag = false,
    String? imageAsset,
    String? imageUrl,
    bool clearImageUrl = false,
    String? notes,
    bool clearNotes = false,
    bool? remindersPaused,
    DateTime? resumeAt,
    bool clearResumeAt = false,
    DateTime? pausedAt,
    bool clearPausedAt = false,
    String? form,
    String? doseInstruction,
    bool clearDoseInstruction = false,
    int? alertAt,
    List<String>? reminderTimes,
    Set<int>? reminderDays,
    int? doseAmount,
    bool? alarmEnabled,
    DateTime? courseStartDate,
    DateTime? courseEndDate,
    bool clearCourseEndDate = false,
    bool? remindersPaused,
    DateTime? remindersResumeAt,
    bool clearRemindersResumeAt = false,
    int? takenLast7Days,
    int? missedLast7Days,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      strength: strength ?? this.strength,
      quantity: quantity ?? this.quantity,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      conditionTag:
          clearConditionTag ? null : conditionTag ?? this.conditionTag,
      conditionTags: conditionTags ?? this.conditionTags,
      imageAsset: imageAsset ?? this.imageAsset,
      imageUrl: clearImageUrl ? null : imageUrl ?? this.imageUrl,
      notes: clearNotes ? null : notes ?? this.notes,
      remindersPaused: remindersPaused ?? this.remindersPaused,
      resumeAt: clearResumeAt ? null : resumeAt ?? this.resumeAt,
      pausedAt: clearPausedAt ? null : pausedAt ?? this.pausedAt,
      form: form ?? this.form,
      doseInstruction:
          clearDoseInstruction ? null : doseInstruction ?? this.doseInstruction,
      alertAt: alertAt ?? this.alertAt,
      reminderTimes: reminderTimes ?? this.reminderTimes,
      reminderDays: reminderDays ?? this.reminderDays,
      doseAmount: doseAmount ?? this.doseAmount,
      alarmEnabled: alarmEnabled ?? this.alarmEnabled,
      courseStartDate: courseStartDate ?? this.courseStartDate,
      courseEndDate:
          clearCourseEndDate ? null : courseEndDate ?? this.courseEndDate,
      remindersPaused: remindersPaused ?? this.remindersPaused,
      remindersResumeAt: clearRemindersResumeAt
          ? null
          : remindersResumeAt ?? this.remindersResumeAt,
      takenLast7Days: takenLast7Days ?? this.takenLast7Days,
      missedLast7Days: missedLast7Days ?? this.missedLast7Days,
    );
  }

  Medicine takenOne() => copyWith(quantity: quantity - 1);

  bool get isLow => quantity <= 10;
  bool get isExpired => isExpiredAt(const RealClock().now());

  bool isExpiredAt(DateTime today) {
    return expiryDate.isBefore(DateTime(today.year, today.month, today.day));
  }
}

DateTime _dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);
