/// Local wall clock minutes. Equal endpoints mean the window is disabled.
abstract final class QuietWindow {
  static bool contains(DateTime time, int start, int end) {
    final minute = time.hour * 60 + time.minute;
    if (start == end) return false;
    return start < end
        ? minute >= start && minute < end
        : minute >= start || minute < end;
  }
}
