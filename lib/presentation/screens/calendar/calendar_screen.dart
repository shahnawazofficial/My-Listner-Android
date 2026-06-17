import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/presentation/providers/calendar_provider.dart';
import 'package:my_listener/presentation/widgets/calendar/calendar_grid.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calState = ref.watch(calendarProvider);
    final entriesByDate = ref.watch(entriesByDateProvider);
    final customTheme = ref.watch(customThemeProvider);

    // Selected date entries
    final selectedEntries = calState.selectedDate != null
        ? (entriesByDate[DateTime(
                calState.selectedDate!.year,
                calState.selectedDate!.month,
                calState.selectedDate!.day,
              )] ??
            [])
        : <EntryEntity>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: customTheme.bgGradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Sliver App Bar ────────────────────────────────────────────────
            _CalendarSliverAppBar(
              focusedMonth: calState.focusedMonth,
              theme: customTheme,
              onPrevMonth: () => ref.read(calendarProvider.notifier).previousMonth(),
              onNextMonth: () => ref.read(calendarProvider.notifier).nextMonth(),
              onToday: () {
                HapticFeedback.lightImpact();
                ref.read(calendarProvider.notifier).goToToday();
              },
            ),

            // ── Calendar Grid ──────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                decoration: BoxDecoration(
                  color: customTheme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: customTheme.cardBorder,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: customTheme.primary.withAlpha(8),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
                  child: CalendarGrid(
                    focusedMonth: calState.focusedMonth,
                    selectedDate: calState.selectedDate,
                    entriesByDate: entriesByDate,
                    onDaySelected: (date) {
                      HapticFeedback.selectionClick();
                      ref.read(calendarProvider.notifier).selectDate(date);
                    },
                    theme: customTheme,
                  ),
                ),
              ),
            ),

            // ── Legend ────────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _Legend(theme: customTheme, entriesByDate: entriesByDate),
            ),

            // ── Selected Date Entries ─────────────────────────────────────────
            if (calState.selectedDate != null)
              SliverToBoxAdapter(
                child: _SelectedDateSection(
                  selectedDate: calState.selectedDate!,
                  entries: selectedEntries,
                  theme: customTheme,
                ),
              ),

            // ── Month overview (all entries this month) when nothing selected ──
            if (calState.selectedDate == null)
              _MonthEntriesSliver(
                focusedMonth: calState.focusedMonth,
                entriesByDate: entriesByDate,
                theme: customTheme,
              ),

            // Bottom padding
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

// ─── Sliver App Bar ───────────────────────────────────────────────────────────

class _CalendarSliverAppBar extends ConsumerWidget {
  const _CalendarSliverAppBar({
    required this.focusedMonth,
    required this.theme,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onToday,
  });

  final DateTime focusedMonth;
  final CustomTheme theme;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthLabel = DateFormat('MMMM yyyy').format(focusedMonth);
    final now = DateTime.now();
    final isCurrentMonth =
        focusedMonth.year == now.year && focusedMonth.month == now.month;

    return SliverAppBar(
      pinned: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      title: null,
      flexibleSpace: FlexibleSpaceBar(
        background: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textPrimary),
                  onPressed: () {
                    ref.read(bottomNavIndexProvider.notifier).state = AppConstants.bottomNavHome;
                    context.go(AppRoutes.home);
                  },
                ),
                const SizedBox(width: 8),
                // Month + year
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.2),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      monthLabel,
                      key: ValueKey(monthLabel),
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                ),

                // Today button (only when not on current month)
                if (!isCurrentMonth)
                  TextButton(
                    onPressed: onToday,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    child: const Text(
                      'Today',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),

                // Prev / Next month buttons
                _NavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: onPrevMonth,
                  theme: theme,
                ),
                const SizedBox(width: 4),
                _NavButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: onNextMonth,
                  theme: theme,
                ),
              ],
            ),
          ),
        ),
      ),
      expandedHeight: 64,
      collapsedHeight: 64,
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap, required this.theme});

  final IconData icon;
  final VoidCallback onTap;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.cardBorder),
        ),
        child: Icon(icon, color: theme.primary, size: 22),
      ),
    );
  }
}

// ─── Legend ───────────────────────────────────────────────────────────────────

class _Legend extends StatelessWidget {
  const _Legend({required this.theme, required this.entriesByDate});

  final CustomTheme theme;
  final Map<DateTime, List<EntryEntity>> entriesByDate;

  @override
  Widget build(BuildContext context) {
    final totalEntries = entriesByDate.values.fold<int>(0, (sum, e) => sum + e.length);
    final activeDays = entriesByDate.keys.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          // Dot legend
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: theme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Entry exists',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Stats
          if (totalEntries > 0)
            Text(
              '$totalEntries ${totalEntries == 1 ? 'entry' : 'entries'} · $activeDays ${activeDays == 1 ? 'day' : 'days'}',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.primary,
              ),
            ),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms, duration: 350.ms);
  }
}

// ─── Selected Date Section ────────────────────────────────────────────────────

class _SelectedDateSection extends StatelessWidget {
  const _SelectedDateSection({
    required this.selectedDate,
    required this.entries,
    required this.theme,
  });

  final DateTime selectedDate;
  final List<EntryEntity> entries;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    final dayLabel = DateFormat('EEEE, MMMM d').format(selectedDate);
    final now = DateTime.now();
    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date heading
          Row(
            children: [
              Expanded(
                child: Text(
                  isToday ? 'Today — $dayLabel' : dayLabel,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              // New entry for this date
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.entryEditor),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'New',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: theme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 300.ms),

          const SizedBox(height: 8),

          if (entries.isEmpty)
            _EmptyDay(theme: theme).animate().fadeIn(delay: 100.ms)
          else
            ...entries.asMap().entries.map(
                  (e) => _CalendarEntryTile(
                    entry: e.value,
                    theme: theme,
                    animDelay: Duration(milliseconds: 80 * e.key),
                  ),
                ),
        ],
      ),
    );
  }
}

// ─── Empty Day ────────────────────────────────────────────────────────────────

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.theme});
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.edit_note_rounded,
            color: theme.textSecondary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No entries on this day',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tap "New" to write something for this day.',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Calendar Entry Tile ──────────────────────────────────────────────────────

class _CalendarEntryTile extends StatelessWidget {
  const _CalendarEntryTile({
    required this.entry,
    required this.theme,
    required this.animDelay,
  });

  final EntryEntity entry;
  final CustomTheme theme;
  final Duration animDelay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.entryDetail, extra: entry),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.cardBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.primary.withAlpha(8),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Accent indicator
            Container(
              width: 4,
              height: 44,
              decoration: BoxDecoration(
                color: theme.primary,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      color: theme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Time + chevron
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  DateFormat('h:mm a').format(entry.createdAt),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: theme.textHint,
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: animDelay, duration: 300.ms)
        .slideY(begin: 0.06, end: 0, delay: animDelay, duration: 300.ms, curve: Curves.easeOut);
  }
}

// ─── Month Entries Sliver (no date selected) ──────────────────────────────────

class _MonthEntriesSliver extends StatelessWidget {
  const _MonthEntriesSliver({
    required this.focusedMonth,
    required this.entriesByDate,
    required this.theme,
  });

  final DateTime focusedMonth;
  final Map<DateTime, List<EntryEntity>> entriesByDate;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    // Collect all entries for this month, sorted newest first
    final monthEntries = entriesByDate.entries
        .where((e) => e.key.year == focusedMonth.year && e.key.month == focusedMonth.month)
        .expand((e) => e.value)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (monthEntries.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _NoMonthEntries(
            month: DateFormat('MMMM').format(focusedMonth),
            theme: theme,
          ).animate().fadeIn(delay: 200.ms),
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Text(
              '${DateFormat('MMMM').format(focusedMonth)} · ${monthEntries.length} ${monthEntries.length == 1 ? 'entry' : 'entries'}',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: theme.textSecondary,
              ),
            ).animate().fadeIn(delay: 100.ms),

            const SizedBox(height: 10),

            ...monthEntries.asMap().entries.map(
                  (e) => _CalendarEntryTile(
                    entry: e.value,
                    theme: theme,
                    animDelay: Duration(milliseconds: 60 * e.key),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _NoMonthEntries extends StatelessWidget {
  const _NoMonthEntries({required this.month, required this.theme});
  final String month;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.cardBorder,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 36,
            color: theme.textHint,
          ),
          const SizedBox(height: 10),
          Text(
            'No entries in $month',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a day on the calendar to write your first\nentry for this month.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              color: theme.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
