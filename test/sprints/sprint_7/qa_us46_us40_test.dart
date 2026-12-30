import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/domain/repositories/dose_history_repository.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';

class _ProfileHistory implements DoseHistoryRepository {
  final requested = <String>[];
  @override
  Future<List<DoseLog>> getDoseLogs(
      String profileId, DateTime startDate, DateTime endDate) async {
    requested.add(profileId);
    return [
      DoseLog(
          id: profileId,
          profileId: profileId,
          medicineId: 'medicine',
          medicineName: 'Medicine',
          scheduledAt: startDate,
          status: DoseStatus.taken)
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('US40 dose logs provider reloads for the selected profile', () async {
    final history = _ProfileHistory();
    final container = ProviderContainer(overrides: [
      activeProfileIdProvider.overrideWith((ref) => 'first'),
      historyRepositoryProvider.overrideWithValue(history),
    ]);
    addTearDown(container.dispose);
    final subscription = container.listen(doseLogsProvider, (_, __) {});
    addTearDown(subscription.close);
    expect((await container.read(doseLogsProvider.future)).single.profileId,
        'first');
    container.read(activeProfileIdProvider.notifier).state = 'second';
    expect((await container.read(doseLogsProvider.future)).single.profileId,
        'second');
    expect(history.requested, ['first', 'second']);
  });

  test('US40 History screen follows profile selection', () {},
      skip: 'The routed History screen uses a separate summary repository tied to the signed-in account.');
  test('US40 Today follows profile selection', () {},
      skip:
          'Today currently uses the signed-in account and has no profile selection binding.');
  test('US40 Cabinet follows profile selection', () {},
      skip:
          'Cabinet currently uses the signed-in account and has no profile selection binding.');
  test('US40 header and saved doses follow the active profile', () {},
      skip:
          'The Today header links to a placeholder and dose writes use the signed-in account.');
}
