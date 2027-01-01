import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/features/family/domain/models/family_live_models.dart';
import 'package:okhati/features/family/domain/models/family_member.dart';
import 'package:okhati/features/family/domain/repositories/family_live_repository.dart';
import 'package:okhati/features/family/presentation/views/member_view.dart';

void main() {
  testWidgets('member dose view reflects new Firestore-style stream values',
      (WidgetTester tester) async {
    final _FakeFamilyLiveRepository repository = _FakeFamilyLiveRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [familyLiveRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            flutter_l10n.GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: MemberView(profileId: 'parent-1'),
        ),
      ),
    );
    repository.today.add(_snapshot(MemberDoseStatus.pending));
    await tester.pumpAndSettle();

    expect(find.text('Amlodipine'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    repository.today.add(_snapshot(MemberDoseStatus.taken));
    await tester.pumpAndSettle();

    expect(find.text('Taken'), findsOneWidget);
  });
}

MemberTodaySnapshot _snapshot(MemberDoseStatus status) => MemberTodaySnapshot(
      doses: [
        MemberDose(
          id: 'dose-1',
          medicineId: 'medicine-1',
          medicineName: 'Amlodipine',
          strength: '5 mg',
          scheduledAt: DateTime(2026, 12, 16, 8),
          status: status,
        ),
      ],
      isFromCache: false,
    );

class _FakeFamilyLiveRepository implements FamilyLiveRepository {
  final StreamController<MemberTodaySnapshot> today =
      StreamController<MemberTodaySnapshot>.broadcast();

  @override
  Stream<List<FamilyProfile>> watchMembers() => Stream.value(const [
        FamilyProfile(id: 'parent-1', name: 'Parent', role: FamilyRole.owner),
      ]);

  @override
  Stream<MemberTodaySnapshot> watchMemberToday(String profileId) =>
      today.stream;
}
