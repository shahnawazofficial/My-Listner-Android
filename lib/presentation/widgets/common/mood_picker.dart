import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/presentation/providers/settings_provider.dart';

/// Inline horizontal mood selector.
/// Displays all 6 moods as pressable emoji circles.
/// [selected] is the currently selected mood (null = none).
/// [onMoodSelected] is called with the new mood, or null to deselect.
class MoodPicker extends StatelessWidget {
  const MoodPicker({
    super.key,
    required this.selected,
    required this.onMoodSelected,
    required this.isDark,
  });

  final Mood? selected;
  final void Function(Mood?) onMoodSelected;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ...Mood.values.asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _MoodChip(
                    mood: e.value,
                    isSelected: selected == e.value,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      // Tap again to deselect
                      onMoodSelected(selected == e.value ? null : e.value);
                    },
                  ).animate().scale(
                        delay: Duration(milliseconds: e.key * 40),
                        duration: 350.ms,
                        curve: Curves.elasticOut,
                      ),
                ),
              ),
        ],
      ),
    );
  }
}

// ─── Individual Mood Chip ─────────────────────────────────────────────────────

class _MoodChip extends ConsumerWidget {
  const _MoodChip({
    required this.mood,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  final Mood mood;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final moodStyle = settings.moodStyle;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isSelected
              ? mood.color.withAlpha(isDark ? 60 : 40)
              : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? mood.color
                : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: mood.color.withAlpha(80),
                    blurRadius: 12,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.22 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: Text(
                mood.emojiForStyle(moodStyle),
                style: const TextStyle(fontSize: 26),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected
                    ? mood.color
                    : (isDark
                        ? const Color(0xFF9B9EBD)
                        : const Color(0xFF6B6F8E)),
              ),
              child: Text(mood.label),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Compact Mood Badge ───────────────────────────────────────────────────────

/// Small inline badge showing a mood emoji + label.
/// Used in entry cards, detail screen meta row, etc.
class MoodBadge extends ConsumerWidget {
  const MoodBadge({
    super.key,
    required this.mood,
    this.showLabel = false,
    this.size = MoodBadgeSize.medium,
  });

  final Mood mood;
  final bool showLabel;
  final MoodBadgeSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(settingsProvider);
    final moodStyle = settings.moodStyle;

    final emojiSize = switch (size) {
      MoodBadgeSize.small => 13.0,
      MoodBadgeSize.medium => 16.0,
      MoodBadgeSize.large => 22.0,
    };
    final labelSize = switch (size) {
      MoodBadgeSize.small => 10.0,
      MoodBadgeSize.medium => 12.0,
      MoodBadgeSize.large => 14.0,
    };
    final padding = switch (size) {
      MoodBadgeSize.small => const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      MoodBadgeSize.medium => const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      MoodBadgeSize.large => const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    };

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: mood.color.withAlpha(isDark ? 50 : 35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: mood.color.withAlpha(isDark ? 100 : 80),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(mood.emojiForStyle(moodStyle), style: TextStyle(fontSize: emojiSize)),
          if (showLabel) ...[
            const SizedBox(width: 4),
            Text(
              mood.label,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: labelSize,
                fontWeight: FontWeight.w700,
                color: mood.color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum MoodBadgeSize { small, medium, large }
