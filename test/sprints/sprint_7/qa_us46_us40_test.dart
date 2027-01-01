import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/di/providers.dart' show authUserProvider;
import 'package:okhati/features/family/domain/models/managed_profile.dart';
import 'package:okhati/features/family/presentation/active_profile_provider.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';

class _ProfileHistory implements DoseHistoryRepository {
  final requested = <String>[];
  @override
  Future<List<DoseLog>> getDoseLogs(
    String profileId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    requested.add(profileId);
    return [
      DoseLog(
        id: profileId,
        profileId: profileId,
        medicineId: 'medicine',
        medicineName: 'Medicine',
        scheduledAt: startDate,
        status: DoseStatus.taken,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('US40 dose logs provider reloads for the selected profile', () async {
    final history = _ProfileHistory();
    final container = ProviderContainer(
      overrides: [
        authUserProvider.overrideWith((ref) => Stream.value(null)),
        historyRepositoryProvider.overrideWithValue(history),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authUserProvider.future);
    const first = ManagedProfile(
      id: 'first',
      familyId: 'family',
      name: 'First',
      relationship: 'Parent',
    );
    const second = ManagedProfile(
      id: 'second',
      familyId: 'family',
      name: 'Second',
      relationship: 'Parent',
    );
    container.read(activeProfileProvider.notifier).state = first;
    final subscription = container.listen(doseLogsProvider, (_, __) {});
    addTearDown(subscription.close);
    expect(
      (await container.read(doseLogsProvider.future)).single.profileId,
      'first',
    );
    container.read(activeProfileProvider.notifier).state = second;
    expect(
      (await container.read(doseLogsProvider.future)).single.profileId,
      'second',
    );
    expect(history.requested, ['first', 'second']);
  });

  test(
    'US40 History screen follows profile selection',
    () {},
    skip:
        'The routed History screen uses a separate summary repository tied to the signed-in account.',
  );
  test(
    'US40 Today follows profile selection',
    () {},
    skip:
        'Today currently uses the signed-in account and has no profile selection binding.',
  );
  test(
    'US40 Cabinet follows profile selection',
    () {},
    skip:
        'Cabinet currently uses the signed-in account and has no profile selection binding.',
  );
  test(
    'US40 header and saved doses follow the active profile',
    () {},
    skip:
        'The Today header links to a placeholder and dose writes use the signed-in account.',
  );
}
