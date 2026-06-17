import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/presentation/widgets/calendar/day_cell.dart';

/// Full month calendar grid — shows weekday headers and all days.
class CalendarGrid extends StatelessWidget {
  const CalendarGrid({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.entriesByDate,
    required this.onDaySelected,
    required this.theme,
  });

  /// First day of the displayed month
  final DateTime focusedMonth;

  /// Currently selected date (may be null)
  final DateTime? selectedDate;

  /// Precomputed entries map: date-only → list of entries
  final Map<DateTime, List<EntryEntity>> entriesByDate;

  /// Callback when a day cell is tapped
  final void Function(DateTime date) onDaySelected;

  final CustomTheme theme;

  static const _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);
    final selectedKey = selectedDate != null
        ? DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day)
        : null;

    // Build the 42-cell day grid
    final cells = _buildDayCells(focusedMonth, todayKey, selectedKey);

    return Column(
      children: [
        // ── Weekday headers ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: _weekDays
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: d == 'Sat' || d == 'Sun'
                              ? theme.primary
                              : theme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),

        const SizedBox(height: 4),

        // ── Day grid (6 rows × 7 columns) ──────────────────────────────────
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 0,
            crossAxisSpacing: 0,
            childAspectRatio: 0.9,
          ),
          itemCount: cells.length,
          itemBuilder: (context, index) => cells[index],
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 250.ms)
        .slideX(begin: 0.04, end: 0, duration: 250.ms, curve: Curves.easeOut);
  }

  List<Widget> _buildDayCells(
    DateTime month,
    DateTime todayKey,
    DateTime? selectedKey,
  ) {
    // First weekday of the month (Monday = 1 … Sunday = 7)
    final firstDay = DateTime(month.year, month.month, 1);
    // Dart weekday: Mon=1, Sun=7. We want Mon-first grid.
    final leadingBlanks = (firstDay.weekday - 1) % 7;
    final daysInMonth =
        DateTime(month.year, month.month + 1, 0).day; // last day of month
    const totalCells = 42; // always 6 rows

    return List.generate(totalCells, (index) {
      final dayNumber = index - leadingBlanks + 1;

      // ── Leading/trailing blanks (adjacent month overflow) ─────────────────
      if (dayNumber < 1 || dayNumber > daysInMonth) {
        // Show overflow day numbers dimmed (previous / next month)
        int overflowDay;
        const isCurrentMonth = false;

        if (dayNumber < 1) {
          // Days from previous month
          final prevMonthDays = DateTime(month.year, month.month, 0).day;
          overflowDay = prevMonthDays + dayNumber;
        } else {
          // Days from next month
          overflowDay = dayNumber - daysInMonth;
        }

        return DayCell(
          day: overflowDay,
          isToday: false,
          isSelected: false,
          hasEntries: false,
          entryCount: 0,
          isCurrentMonth: isCurrentMonth,
          onTap: () {},
          theme: theme,
        );
      }

      // ── Current month day ──────────────────────────────────────────────────
      final date = DateTime(month.year, month.month, dayNumber);
      final dateKey = DateTime(date.year, date.month, date.day);
      final entries = entriesByDate[dateKey] ?? [];
      final isToday = dateKey == todayKey;
      final isSelected =
          selectedKey != null && dateKey == selectedKey;

      return DayCell(
        day: dayNumber,
        isToday: isToday,
        isSelected: isSelected,
        hasEntries: entries.isNotEmpty,
        entryCount: entries.length,
        isCurrentMonth: true,
        onTap: () => onDaySelected(date),
        theme: theme,
      );
    });
  }
}
