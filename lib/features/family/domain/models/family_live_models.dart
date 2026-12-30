import 'family_member.dart';

class FamilyProfile {
  const FamilyProfile({
    required this.id,
    required this.name,
    required this.role,
  });

  final String id;
  final String name;
  final FamilyRole role;
}

enum MemberDoseStatus { taken, missed, skipped, pending }

class MemberDose {
  const MemberDose({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.strength,
    required this.scheduledAt,
    required this.status,
  });

  final String id;
  final String medicineId;
  final String medicineName;
  final String strength;
  final DateTime scheduledAt;
  final MemberDoseStatus status;
}

class MemberTodaySnapshot {
  const MemberTodaySnapshot({
    required this.doses,
    required this.isFromCache,
  });

  final List<MemberDose> doses;
  final bool isFromCache;
}
