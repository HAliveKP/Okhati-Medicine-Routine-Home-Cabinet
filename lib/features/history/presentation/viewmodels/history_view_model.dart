import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/di/providers.dart';

import '../../domain/models/history_entry.dart';
import '../../domain/repositories/history_repository.dart';

enum HistoryFilter { sevenDays, thirtyDays, all, missed }

class HistoryState {
  const HistoryState({
    this.entries = const <HistoryEntry>[],
    this.weeklyStats,
    this.filter = HistoryFilter.sevenDays,
    this.isLoading = true,
    this.now = const RealClock(),
  });

  final List<HistoryEntry> entries;
  final WeeklyStats? weeklyStats;
  final HistoryFilter filter;
  final bool isLoading;
  final Clock now;

  List<HistoryEntry> get visibleEntries {
    if (filter == HistoryFilter.missed) {
      return entries
          .where((entry) => entry.status == HistoryStatus.missed)
          .toList(growable: false);
    }
    if (filter == HistoryFilter.all) return entries;
    final DateTime now = this.now.now();
    final int days = filter == HistoryFilter.sevenDays ? 7 : 30;
    final DateTime cutoff = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days - 1));
    return entries.where((entry) {
      final DateTime? scheduledAt = entry.scheduledAt;
      return scheduledAt == null || !scheduledAt.isBefore(cutoff);
    }).toList(growable: false);
  }

  HistoryState copyWith({
    List<HistoryEntry>? entries,
    WeeklyStats? weeklyStats,
    HistoryFilter? filter,
    bool? isLoading,
    Clock? now,
  }) =>
      HistoryState(
        entries: entries ?? this.entries,
        weeklyStats: weeklyStats ?? this.weeklyStats,
        filter: filter ?? this.filter,
        isLoading: isLoading ?? this.isLoading,
        now: now ?? this.now,
      );
}

class HistoryViewModel extends StateNotifier<HistoryState> {
  HistoryViewModel(this._repository, Clock clock)
      : super(HistoryState(now: clock));

  final HistoryRepository _repository;

  Future<void> load() async {
    final (List<HistoryEntry> entries, WeeklyStats stats) = (
      await _repository.listEntries(),
      await _repository.loadWeeklyStats(),
    );
    state = state.copyWith(
      entries: entries,
      weeklyStats: stats,
      isLoading: false,
    );
  }

  void setFilter(HistoryFilter filter) =>
      state = state.copyWith(filter: filter);
}

final historySummaryRepositoryProvider = Provider<HistoryRepository>(
  (ref) => throw StateError('HistoryRepository must be provided by the app.'),
);

final historyViewModelProvider =
    StateNotifierProvider<HistoryViewModel, HistoryState>((ref) {
  final HistoryViewModel model = HistoryViewModel(
    ref.watch(historySummaryRepositoryProvider),
    ref.watch(clockProvider),
  );
  model.load();
  return model;
});
