import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';
import 'package:my_listener/presentation/providers/search_provider.dart';
import 'package:my_listener/presentation/providers/tag_provider.dart';
import 'package:my_listener/presentation/widgets/common/mood_picker.dart';
import 'package:my_listener/presentation/widgets/home/entry_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _queryCtrl;
  late final FocusNode _focusNode;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _queryCtrl = TextEditingController();
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final current = ref.read(searchProvider).filters;
      ref.read(searchProvider.notifier).search(current.copyWith(query: value));
    });
  }

  void _applyFilter(SearchFilters filters) {
    ref.read(searchProvider.notifier).search(filters);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(searchProvider);
    final filters = state.filters;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: _SearchAppBar(
        queryCtrl: _queryCtrl,
        focusNode: _focusNode,
        isDark: isDark,
        onChanged: _onQueryChanged,
        onClear: () {
          _queryCtrl.clear();
          ref.read(searchProvider.notifier).clearAll();
        },
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Filter bar ─────────────────────────────────────────────────
          _FilterBar(
            filters: filters,
            isDark: isDark,
            onFiltersChanged: _applyFilter,
          ),

          // ── Results ────────────────────────────────────────────────────
          Expanded(
            child: _buildResults(state, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(SearchState state, bool isDark) {
    if (!state.filters.hasActiveFilters) {
      return _HintState(isDark: isDark);
    }

    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
      );
    }

    if (state.results.isEmpty) {
      return _EmptyResults(isDark: isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      physics: const BouncingScrollPhysics(),
      itemCount: state.results.length,
      itemBuilder: (context, index) {
        final entry = state.results[index];
        return EntryCard(
          key: ValueKey(entry.id),
          entry: entry,
          animationDelay: Duration(milliseconds: index * 50),
          onTap: () => context.push(AppRoutes.entryDetail, extra: entry),
        );
      },
    );
  }
}

// ─── Search App Bar ───────────────────────────────────────────────────────────

class _SearchAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SearchAppBar({
    required this.queryCtrl,
    required this.focusNode,
    required this.isDark,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController queryCtrl;
  final FocusNode focusNode;
  final bool isDark;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Back',
      ),
      title: TextField(
        controller: queryCtrl,
        focusNode: focusNode,
        onChanged: onChanged,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        decoration: InputDecoration(
          hintText: 'Search entries…',
          hintStyle: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
          ),
          border: InputBorder.none,
          filled: false,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: onClear,
          tooltip: 'Clear search',
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
        ),
      ],
    );
  }
}

// ─── Filter Bar ───────────────────────────────────────────────────────────────

class _FilterBar extends ConsumerStatefulWidget {
  const _FilterBar({
    required this.filters,
    required this.isDark,
    required this.onFiltersChanged,
  });

  final SearchFilters filters;
  final bool isDark;
  final ValueChanged<SearchFilters> onFiltersChanged;

  @override
  ConsumerState<_FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<_FilterBar> {
  Future<void> _showMoodPicker() async {
    final isDark = widget.isDark;
    final selected = await showModalBottomSheet<Mood?>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MoodPickerSheet(
        selected: widget.filters.mood,
        isDark: isDark,
      ),
    );
    if (!mounted) return;
    if (selected == null && widget.filters.mood == null) return;
    widget.onFiltersChanged(
      widget.filters.copyWith(
        mood: selected,
        clearMood: selected == null,
      ),
    );
  }

  Future<void> _showDatePicker() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: widget.filters.dateFrom != null && widget.filters.dateTo != null
          ? DateTimeRange(start: widget.filters.dateFrom!, end: widget.filters.dateTo!)
          : null,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (!mounted || range == null) return;
    widget.onFiltersChanged(
      widget.filters.copyWith(dateFrom: range.start, dateTo: range.end),
    );
  }

  Future<void> _showTagPicker() async {
    final selected = await showModalBottomSheet<TagEntity?>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _TagPickerSheet(
        selected: widget.filters.tag,
        isDark: widget.isDark,
      ),
    );
    if (!mounted) return;
    if (selected == null && widget.filters.tag == null) return;
    widget.onFiltersChanged(
      widget.filters.copyWith(tag: selected, clearTag: selected == null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filters;
    final isDark = widget.isDark;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        physics: const BouncingScrollPhysics(),
        children: [
          // Mood filter chip
          _FilterChip(
            label: f.mood != null ? '${f.mood!.emoji} ${f.mood!.label}' : 'Mood',
            icon: Icons.mood_rounded,
            isActive: f.mood != null,
            isDark: isDark,
            onTap: _showMoodPicker,
            onClear: f.mood != null
                ? () => widget.onFiltersChanged(f.copyWith(clearMood: true))
                : null,
          ),
          const SizedBox(width: 8),

          // Date filter chip
          _FilterChip(
            label: f.dateFrom != null
                ? '${DateFormat('MMM d').format(f.dateFrom!)} – ${DateFormat('MMM d').format(f.dateTo ?? f.dateFrom!)}'
                : 'Date',
            icon: Icons.calendar_month_rounded,
            isActive: f.dateFrom != null,
            isDark: isDark,
            onTap: _showDatePicker,
            onClear: f.dateFrom != null
                ? () => widget.onFiltersChanged(
                    f.copyWith(clearDateFrom: true, clearDateTo: true))
                : null,
          ),
          const SizedBox(width: 8),

          // Tag filter chip
          _FilterChip(
            label: f.tag != null ? '#${f.tag!.name}' : 'Tag',
            icon: Icons.label_outline_rounded,
            isActive: f.tag != null,
            isDark: isDark,
            onTap: _showTagPicker,
            onClear: f.tag != null
                ? () => widget.onFiltersChanged(f.copyWith(clearTag: true))
                : null,
          ),

          // Clear all button
          if (f.hasActiveFilters) ...[
            const SizedBox(width: 8),
            _FilterChip(
              label: 'Clear all',
              icon: Icons.filter_list_off_rounded,
              isActive: false,
              isDark: isDark,
              onTap: () => widget.onFiltersChanged(f.clearAll()),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Filter Chip Button ───────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isDark,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withAlpha(isDark ? 50 : 30)
              : (isDark ? AppColors.cardDark : AppColors.cardLight),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? AppColors.primary
                : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isActive
                  ? AppColors.primary
                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: isActive
                    ? AppColors.primary
                    : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onClear!();
                },
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: AppColors.primary.withAlpha(200),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Hint / Empty states ──────────────────────────────────────────────────────

class _HintState extends StatelessWidget {
  const _HintState({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 52))
              .animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text(
            'Search your diary',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 8),
          Text(
            'Search by title, content, mood, date, or tag.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ).animate().fadeIn(delay: 180.ms),
        ],
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📭', style: TextStyle(fontSize: 48))
              .animate()
              .scale(duration: 400.ms, curve: Curves.easeOut),
          const SizedBox(height: 16),
          Text(
            'No entries found',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ).animate().fadeIn(delay: 80.ms),
          const SizedBox(height: 8),
          Text(
            'Try different keywords or clear some filters.',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ).animate().fadeIn(delay: 150.ms),
        ],
      ),
    );
  }
}

// ─── Mood Picker Sheet (for filter) ──────────────────────────────────────────

class _MoodPickerSheet extends StatelessWidget {
  const _MoodPickerSheet({required this.selected, required this.isDark});
  final Mood? selected;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Filter by Mood',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MoodPicker(
              selected: selected,
              isDark: isDark,
              onMoodSelected: (m) => Navigator.of(context).pop(m),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text(
              'Clear mood filter',
              style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─── Tag Picker Sheet (for filter) ───────────────────────────────────────────

class _TagPickerSheet extends ConsumerWidget {
  const _TagPickerSheet({required this.selected, required this.isDark});
  final TagEntity? selected;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(allTagsProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, controller) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Filter by Tag',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: Text(
                'Clear tag filter',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ),
            Expanded(
              child: tagsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, __) => const SizedBox.shrink(),
                data: (tags) {
                  if (tags.isEmpty) {
                    return Center(
                      child: Text(
                        'No tags yet. Create tags in an entry editor.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 14,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: tags.length,
                    itemBuilder: (ctx, i) {
                      final tag = tags[i];
                      final isSelected = selected?.id == tag.id;
                      return ListTile(
                        onTap: () => Navigator.of(ctx).pop(isSelected ? null : tag),
                        leading: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: tag.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        title: Text(
                          tag.name,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 15,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight),
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppColors.primary, size: 20)
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
