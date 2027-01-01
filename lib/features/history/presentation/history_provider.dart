import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../family/presentation/active_profile_provider.dart';
export '../../family/presentation/active_profile_provider.dart'
    show activeProfileIdProvider;

import '../data/datasources/history_remote_datasource.dart';
import '../data/repositories/history_repository_impl.dart';
import '../domain/models/dose_log.dart';
import '../domain/repositories/dose_history_repository.dart';
import '../../../core/di/providers.dart';

final historyRemoteDatasourceProvider =
    Provider<HistoryRemoteDatasource>((ref) {
  return HistoryRemoteDatasource(profile: ref.watch(activeProfileProvider));
});

final historyRepositoryProvider = Provider<DoseHistoryRepository>((ref) {
  return HistoryRepositoryImpl(
    datasource: ref.watch(historyRemoteDatasourceProvider),
  );
});

class DateRangeState {
  final DateTime startDate;
  final DateTime endDate;

  DateRangeState({required this.startDate, required this.endDate});
}

final historyDateRangeProvider = StateProvider<DateRangeState>((ref) {
  final now = ref.watch(clockProvider).now();
  final start = now.subtract(const Duration(days: 30));
  return DateRangeState(startDate: start, endDate: now);
});

final doseLogsProvider = FutureProvider.autoDispose<List<DoseLog>>((ref) async {
  final repository = ref.watch(historyRepositoryProvider);
  final profileId = ref.watch(activeProfileIdProvider);
  final dateRange = ref.watch(historyDateRangeProvider);

  return repository.getDoseLogs(
    profileId,
    dateRange.startDate,
    dateRange.endDate,
  );
});
