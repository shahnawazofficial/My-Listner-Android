import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/presentation/providers/tag_provider.dart';
import 'package:my_listener/presentation/widgets/common/mood_picker.dart';
import 'package:my_listener/presentation/widgets/common/tag_chip.dart';

/// Beautiful card representing a single diary entry in the Home list
class EntryCard extends ConsumerWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    this.animationDelay = Duration.zero,
  });

  final EntryEntity entry;
  final VoidCallback onTap;
  final Duration animationDelay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagsForEntryProvider(entry.id));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final isToday = _isSameDay(entry.createdAt, now);
    final isYesterday = _isSameDay(entry.createdAt, now.subtract(const Duration(days: 1)));

    final dateLabel = isToday
        ? 'Today'
        : isYesterday
            ? 'Yesterday'
            : DateFormat('MMM d, y').format(entry.createdAt);
    final timeLabel = DateFormat('h:mm a').format(entry.createdAt);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withAlpha(isDark ? 10 : 18),
              blurRadius: 12,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Accent bar ──────────────────────────────────────────────
              Container(
                height: 4,
                decoration: const BoxDecoration(
                  gradient: AppGradients.primary,
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Date & time row ────────────────────────────────
                    Row(
                      children: [
                        if (isToday)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(isDark ? 50 : 30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'TODAY',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                letterSpacing: 0.8,
                              ),
                            ),
                          )
                        else
                          Text(
                            dateLabel,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        const Spacer(),
                        Icon(
                          Icons.access_time_rounded,
                          size: 11,
                          color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          timeLabel,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // ── Title & Mood ─────────────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (entry.mood != null) ...[
                          const SizedBox(width: 8),
                          MoodBadge(
                            mood: entry.mood!,
                            size: MoodBadgeSize.small,
                            showLabel: true,
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 5),

                    // ── Content preview ───────────────────────────────────
                    Text(
                      entry.preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        height: 1.5,
                      ),
                    ),

                    // ── Tags (compact) ────────────────────────────────────
                    tagsAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (tags) {
                        if (tags.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: tags
                                .take(3)
                                .map((t) => TagChip(tag: t, compact: true))
                                .toList(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 10),

                    // ── Footer: word count + chevron ──────────────────────
                    Row(
                      children: [
                        Icon(
                          Icons.text_fields_rounded,
                          size: 12,
                          color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${entry.wordCount} word${entry.wordCount == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: animationDelay, duration: 350.ms)
        .slideY(begin: 0.08, end: 0, delay: animationDelay, duration: 350.ms, curve: Curves.easeOut);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
