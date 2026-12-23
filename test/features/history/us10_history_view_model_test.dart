import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/utils/clock.dart';
import 'package:okhati/features/history/domain/models/history_entry.dart';
import 'package:okhati/features/history/domain/repositories/history_repository.dart';
import 'package:okhati/features/history/presentation/viewmodels/history_view_model.dart';

// ---------------------------------------------------------------------------
// Fake repository
// ---------------------------------------------------------------------------

class _FakeHistoryRepository implements HistoryRepository {
  _FakeHistoryRepository({
    this.entries = const [],
    this.throwOnLoad = false,
    this.extraEntriesOnPage2 = const [],
  });

  final List<HistoryEntry> entries;
  final bool throwOnLoad;
  final List<HistoryEntry> extraEntriesOnPage2;

  int lastPageCount = 0;

  @override
  Future<List<HistoryEntry>> listEntries({int pageCount = 1}) async {
    lastPageCount = pageCount;
    if (throwOnLoad) throw Exception('network error');
    if (pageCount >= 2) {
      return [...entries, ...extraEntriesOnPage2];
    }
    return List.unmodifiable(entries);
  }

  @override
  Future<WeeklyStats> loadWeeklyStats() async => const WeeklyStats(
        takenPercent: 90,
        missedCount: 1,
        lowStockCount: 0,
        dailyTaken: [3, 3, 3, 2, 3, 3, 3],
      );
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

HistoryEntry _takenEntry(DateTime at) => HistoryEntry(
      time: '08:00',
      medicine: 'Med',
      strength: '10 mg',
      status: HistoryStatus.taken,
      isYesterday: false,
      scheduledAt: at,
    );

HistoryEntry _missedEntry(DateTime at) => HistoryEntry(
      time: '13:00',
      medicine: 'Med',
      strength: '10 mg',
      status: HistoryStatus.missed,
      isYesterday: false,
      scheduledAt: at,
    );

HistoryViewModel _buildModel(
  HistoryRepository repo, {
  Clock? clock,
}) {
  final Clock c = clock ?? FakeClock(DateTime(2026, 1, 10, 10));
  return HistoryViewModel(repo, c);
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  final DateTime now = DateTime(2026, 1, 10, 10);

  // US10-01: initial load populates entries and clears loading
  test('us10_initial_load_sets_entries', () async {
    final repo = _FakeHistoryRepository(
      entries: [_takenEntry(now.subtract(const Duration(days: 1)))],
    );
    final model = _buildModel(repo);
    await model.load();

    expect(model.state.isLoading, isFalse);
    expect(model.state.hasError, isFalse);
    expect(model.state.entries, hasLength(1));
    expect(model.state.weeklyStats, isNotNull);
  });

  // US10-02: repository throws → hasError is true
  test('us10_load_error_sets_hasError', () async {
    final repo = _FakeHistoryRepository(throwOnLoad: true);
    final model = _buildModel(repo);
    await model.load();

    expect(model.state.isLoading, isFalse);
    expect(model.state.hasError, isTrue);
  });

  // US10-03: empty list from repo → entries empty
  test('us10_empty_entries_handled', () async {
    final repo = _FakeHistoryRepository(entries: []);
    final model = _buildModel(repo);
    await model.load();

    expect(model.state.isLoading, isFalse);
    expect(model.state.entries, isEmpty);
  });

  // US10-04: loadMore extends the date range (repo receives pageCount=2)
  test('us10_load_more_extends_range', () async {
    final DateTime baseDate = now.subtract(const Duration(days: 2));
    final repo = _FakeHistoryRepository(
      entries: [_takenEntry(baseDate)],
      extraEntriesOnPage2: [
        _takenEntry(baseDate.subtract(const Duration(days: 32))),
      ],
    );
    final model = _buildModel(repo);
    await model.load();
    expect(repo.lastPageCount, 1);

    await model.loadMore();
    expect(repo.lastPageCount, 2);
    // Should have 2 unique entries now.
    expect(model.state.entries, hasLength(2));
  });

  // US10-05: filter=missed shows only missed entries
  test('us10_filter_missed_shows_only_missed', () async {
    final repo = _FakeHistoryRepository(
      entries: [
        _takenEntry(now.subtract(const Duration(days: 1))),
        _missedEntry(now.subtract(const Duration(days: 2))),
      ],
    );
    final model = _buildModel(repo);
    await model.load();
    model.setFilter(HistoryFilter.missed);

    final visible = model.state.visibleEntries;
    expect(visible.every((e) => e.status == HistoryStatus.missed), isTrue);
  });

  // US10-06: loadMore returns no new entries → hasMore=false
  test('us10_pagination_no_more_when_empty_page', () async {
    // Page 2 returns the same entries as page 1 (no novel ones).
    final DateTime baseDate = now.subtract(const Duration(days: 2));
    final repo = _FakeHistoryRepository(
      entries: [_takenEntry(baseDate)],
      // extraEntriesOnPage2 is empty by default → no novel entries on page 2
    );
    final model = _buildModel(repo);
    await model.load();

    expect(model.state.hasMore, isTrue);
    await model.loadMore();
    // No novel entries were returned (all were already in page 1).
    expect(model.state.hasMore, isFalse);
  });
}
