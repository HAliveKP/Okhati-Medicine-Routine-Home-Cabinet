import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okhati/core/l10n/app_localizations.dart';
import 'package:okhati/features/family/domain/models/family_group.dart';
import 'package:okhati/features/family/domain/models/family_member.dart';
import 'package:okhati/features/family/domain/repositories/family_group_repository.dart';
import 'package:okhati/features/family/presentation/family_group_provider.dart';
import 'package:okhati/features/family/presentation/views/family_view.dart';

class FakeFamilyGroups implements FamilyGroupRepository {
  final groups = StreamController<FamilyGroup?>.broadcast();
  @override
  Stream<FamilyGroup?> watchMyGroup() => groups.stream;
  @override
  Future<void> createGroup(String name) async {
    groups.add(FamilyGroup(
        id: 'group',
        name: name.trim(),
        myRole: FamilyRole.owner,
        members: const [
          FamilyGroupMember(id: 'me', name: 'Me', role: FamilyRole.owner)
        ]));
  }
}

void main() {
  testWidgets('US37 creates and displays the family using a fake repository',
      (tester) async {
    final repository = FakeFamilyGroups();
    await tester.pumpWidget(ProviderScope(
        overrides: [
          familyGroupRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FamilyView(),
        )));
    repository.groups.add(null);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create family group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'My family');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('My family'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Add profile'), findsOneWidget);
    await repository.groups.close();
  });
}
