import '../models/family_live_models.dart';

abstract interface class FamilyLiveRepository {
  Stream<List<FamilyProfile>> watchMembers();
  Stream<MemberTodaySnapshot> watchMemberToday(String profileId);
}
