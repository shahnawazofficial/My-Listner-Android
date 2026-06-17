import 'package:flutter/material.dart';
import 'package:my_listener/core/theme/custom_theme.dart';

/// A single day cell inside the calendar grid.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.hasEntries,
    required this.entryCount,
    required this.isCurrentMonth,
    required this.onTap,
    required this.theme,
  });

  final int day;
  final bool isToday;
  final bool isSelected;
  final bool hasEntries;
  final int entryCount;
  final bool isCurrentMonth;
  final VoidCallback onTap;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    if (day == 0) return const SizedBox.shrink();

    // ── Background colour ────────────────────────────────────────────────────
    Color? bgColor;
    if (isSelected) {
      bgColor = theme.primary;
    } else if (isToday) {
      bgColor = theme.primary.withAlpha(30);
    }

    // ── Text colour ──────────────────────────────────────────────────────────
    Color textColor;
    if (isSelected) {
      textColor = Colors.white;
    } else if (isToday) {
      textColor = theme.primary;
    } else if (!isCurrentMonth) {
      textColor = theme.textHint;
    } else {
      textColor = theme.textPrimary;
    }

    // ── Dot colour ───────────────────────────────────────────────────────────
    final dotColor = isSelected ? Colors.white.withAlpha(200) : theme.primary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: isToday && !isSelected
              ? Border.all(color: theme.primary, width: 1.5)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Day number
            Text(
              '$day',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                fontWeight: isToday || isSelected || hasEntries
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: textColor,
              ),
            ),

            const SizedBox(height: 2),

            // Entry indicator dots (max 3)
            if (hasEntries)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  entryCount.clamp(1, 3),
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              )
            else
              // Reserve dot row height so all cells are equal
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
