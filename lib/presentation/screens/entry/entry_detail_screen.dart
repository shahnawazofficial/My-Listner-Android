import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/presentation/providers/tag_provider.dart';
import 'package:my_listener/presentation/widgets/common/mood_picker.dart';
import 'package:my_listener/presentation/widgets/common/photo_grid.dart';
import 'package:my_listener/presentation/widgets/common/tag_chip.dart';

import 'package:my_listener/presentation/widgets/editor/block_widgets.dart';
import 'package:my_listener/domain/entities/entry_block.dart';

/// Read-only detail view of a diary entry.
/// Tapping the edit button opens [EntryEditorScreen] for editing.
class EntryDetailScreen extends ConsumerWidget {
  const EntryDetailScreen({super.key, required this.entry});

  final EntryEntity entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customTheme = ref.watch(customThemeProvider);
    final dateLabel = DateFormat('EEEE, MMMM d, y').format(entry.createdAt);
    final timeLabel = DateFormat('h:mm a').format(entry.createdAt);
    final updatedLabel = entry.updatedAt.isAfter(
          entry.createdAt.add(const Duration(seconds: 5)),
        )
        ? 'Edited ${DateFormat('MMM d, h:mm a').format(entry.updatedAt)}'
        : null;

    final hasMediaBlocks = entry.blocks.any((b) => b is! TextBlock);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: customTheme.textPrimary),
        ),
        title: Text(
          'Entry',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: customTheme.textPrimary,
          ),
        ),
        actions: [
          // AI Assistant Sparkle button
          IconButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              context.push(
                AppRoutes.aiAssistant,
                extra: {'title': entry.title, 'content': entry.plainText},
              );
            },
            icon: ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [customTheme.primary, customTheme.primary.withAlpha(150)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
              ),
            ),
            tooltip: 'AI Assistant',
          ),

          // Edit button
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => _openEditor(context, entry),
              icon: Icon(Icons.edit_rounded, size: 16, color: customTheme.primary),
              label: Text(
                'Edit',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: customTheme.primary,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: customTheme.primary,
              ),
            ),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: customTheme.bgGradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Date / Meta ────────────────────────────────────────────────
                _MetaRow(
                  dateLabel: dateLabel,
                  timeLabel: timeLabel,
                  updatedLabel: updatedLabel,
                  theme: customTheme,
                  wordCount: entry.wordCount,
                  mood: entry.mood,
                ).animate().fadeIn(duration: 300.ms),

                const SizedBox(height: 20),

                // ── Photos ─────────────────────────────────────────────────────
                // Hide legacy photo grid if there are block-based media elements to avoid duplicates
                if (!hasMediaBlocks) ...[
                  PhotoGrid(
                    entryId: entry.id,
                    allowDelete: false,
                  ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
                  const SizedBox(height: 8),
                ],

                // ── Title ──────────────────────────────────────────────────────
                if (entry.title.trim().isNotEmpty) ...[
                  Text(
                    entry.title,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: customTheme.textPrimary,
                      height: 1.25,
                    ),
                  ).animate().fadeIn(delay: 80.ms, duration: 400.ms).slideY(
                        begin: 0.1,
                        end: 0,
                        delay: 80.ms,
                        duration: 400.ms,
                        curve: Curves.easeOut,
                      ),
                  const SizedBox(height: 16),
                  Divider(color: customTheme.cardBorder),
                  const SizedBox(height: 16),
                ],

                // ── Content ────────────────────────────────────────────────────
                entry.blocks.isEmpty || (entry.blocks.length == 1 && entry.blocks.first is TextBlock && (entry.blocks.first as TextBlock).text.trim().isEmpty)
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Text(
                            'This entry has no content.',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              color: customTheme.textHint,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: entry.blocks.asMap().entries.map((item) {
                          return BlockWidget(
                            block: item.value,
                            index: item.key,
                            isEditable: false,
                          );
                        }).toList(),
                      ).animate().fadeIn(delay: 150.ms, duration: 500.ms),

                // -- Tags -----------------------------------------------------
                _TagsRow(entryId: entry.id)
                    .animate()
                    .fadeIn(delay: 220.ms, duration: 350.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, EntryEntity entry) async {
    final result = await context.push<dynamic>(
      AppRoutes.entryEditor,
      extra: entry,
    );
    // If the entry was deleted pop detail screen too
    if (result == 'deleted' && context.mounted) {
      HapticFeedback.mediumImpact();
      context.pop('deleted');
    }
  }
}

// ─── Meta Row ─────────────────────────────────────────────────────────────────

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.dateLabel,
    required this.timeLabel,
    required this.updatedLabel,
    required this.theme,
    required this.wordCount,
    required this.mood,
  });

  final String dateLabel;
  final String timeLabel;
  final String? updatedLabel;
  final CustomTheme theme;
  final int wordCount;
  final Mood? mood;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontFamily: 'Nunito', fontSize: 13, fontWeight: FontWeight.w500);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 13, color: theme.primary),
              const SizedBox(width: 6),
              Text(dateLabel, style: style.copyWith(color: theme.textSecondary)),
              const SizedBox(width: 10),
              Icon(Icons.access_time_rounded, size: 13, color: theme.primary),
              const SizedBox(width: 4),
              Text(timeLabel, style: style.copyWith(color: theme.textSecondary)),
              if (mood != null) ...[
                const Spacer(),
                MoodBadge(mood: mood!, size: MoodBadgeSize.small, showLabel: true),
              ],
            ],
          ),
          if (updatedLabel != null || wordCount > 0) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                if (wordCount > 0) ...[
                  Icon(Icons.text_fields_rounded, size: 13, color: theme.primary),
                  const SizedBox(width: 6),
                  Text('$wordCount words', style: style.copyWith(color: theme.textSecondary)),
                ],
                if (updatedLabel != null) ...[
                  const SizedBox(width: 10),
                  Icon(Icons.edit_rounded, size: 12, color: theme.primary),
                  const SizedBox(width: 4),
                  Text(updatedLabel!, style: style.copyWith(color: theme.textSecondary, fontSize: 12)),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// --- Tags Row (detail view) ---------------------------------------------------

class _TagsRow extends ConsumerWidget {
  const _TagsRow({required this.entryId});
  final int entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagsForEntryProvider(entryId));
    return tagsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (tags) {
        if (tags.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tags
                .map((tag) => TagChip(tag: tag, compact: false))
                .toList(),
          ),
        );
      },
    );
  }
}
