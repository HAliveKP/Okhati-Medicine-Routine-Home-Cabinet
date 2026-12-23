import 'package:okhati/features/history/domain/models/history_entry.dart';

abstract class HistoryRepository {
  /// Lists history entries. [pageCount] indicates how many 30-day pages to
  /// load (default 1). Implementations may ignore this and return all entries.
  Future<List<HistoryEntry>> listEntries({int pageCount = 1});
  Future<WeeklyStats> loadWeeklyStats();
}
