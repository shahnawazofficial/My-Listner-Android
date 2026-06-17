import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/presentation/providers/entry_provider.dart';

// ─── Date Normalizer ─────────────────────────────────────────────────────────

/// Returns a `DateTime` with only year/month/day (no time) for map keying
DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

// ─── Entries-by-date map provider ────────────────────────────────────────────

/// Derives a `Map<DateTime, List<EntryEntity>>` from the live entries stream.
/// Keys are date-only DateTimes. Automatically reactive — updates whenever
/// an entry is added, edited, or deleted.
final entriesByDateProvider = Provider<Map<DateTime, List<EntryEntity>>>((ref) {
  final entriesAsync = ref.watch(entriesStreamProvider);
  return entriesAsync.when(
    data: (entries) {
      final map = <DateTime, List<EntryEntity>>{};
      for (final entry in entries) {
        final key = _dateOnly(entry.createdAt);
        map.putIfAbsent(key, () => []).add(entry);
      }
      return map;
    },
    loading: () => {},
    error: (_, __) => {},
  );
});

/// Returns only the entries for a specific date
final entriesForDateProvider =
    Provider.autoDispose.family<List<EntryEntity>, DateTime>((ref, date) {
  final byDate = ref.watch(entriesByDateProvider);
  return byDate[_dateOnly(date)] ?? [];
});

// ─── Calendar State ───────────────────────────────────────────────────────────

/// Tracks the currently displayed month and the selected date
class CalendarState {
  const CalendarState({
    required this.focusedMonth,
    this.selectedDate,
  });

  /// First day of the month being displayed
  final DateTime focusedMonth;

  /// The date the user tapped on (may be null = nothing selected)
  final DateTime? selectedDate;

  CalendarState copyWith({
    DateTime? focusedMonth,
    DateTime? selectedDate,
    bool clearSelected = false,
  }) {
    return CalendarState(
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDate: clearSelected ? null : (selectedDate ?? this.selectedDate),
    );
  }
}

class CalendarNotifier extends StateNotifier<CalendarState> {
  CalendarNotifier()
      : super(CalendarState(
          focusedMonth: DateTime(DateTime.now().year, DateTime.now().month),
        ));

  void previousMonth() {
    final current = state.focusedMonth;
    state = state.copyWith(
      focusedMonth: DateTime(current.year, current.month - 1),
      clearSelected: true,
    );
  }

  void nextMonth() {
    final current = state.focusedMonth;
    state = state.copyWith(
      focusedMonth: DateTime(current.year, current.month + 1),
      clearSelected: true,
    );
  }

  void goToToday() {
    final today = DateTime.now();
    state = CalendarState(
      focusedMonth: DateTime(today.year, today.month),
      selectedDate: DateTime(today.year, today.month, today.day),
    );
  }

  void selectDate(DateTime date) {
    final key = DateTime(date.year, date.month, date.day);
    // Deselect if same date tapped again
    if (state.selectedDate != null &&
        state.selectedDate!.year == key.year &&
        state.selectedDate!.month == key.month &&
        state.selectedDate!.day == key.day) {
      state = state.copyWith(clearSelected: true);
    } else {
      state = state.copyWith(selectedDate: key);
    }
  }
}

final calendarProvider =
    StateNotifierProvider.autoDispose<CalendarNotifier, CalendarState>((ref) {
  return CalendarNotifier();
});
