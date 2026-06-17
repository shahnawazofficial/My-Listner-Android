import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/ai/ai_action.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/ai_provider.dart';
import 'package:my_listener/core/services/supabase_service.dart';

/// Full-screen AI Assistant modal.
///
/// Pass [onApplyToEditor] when called from the Entry Editor so the result
/// can be pre-filled. When called from the Detail screen, leave it null —
/// the user can only Copy or close.
class AIAssistantScreen extends ConsumerStatefulWidget {
  const AIAssistantScreen({
    super.key,
    required this.entryTitle,
    required this.entryContent,
    this.onApplyToEditor,
  });

  final String entryTitle;
  final String entryContent;

  /// If provided, shows "Apply to Editor" button that calls this with the AI result.
  /// The original entry is NEVER modified automatically — the callback just
  /// pre-fills the editor which the user still needs to explicitly save.
  final void Function(String result, AIAction action)? onApplyToEditor;

  @override
  ConsumerState<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends ConsumerState<AIAssistantScreen> {
  bool _isOnline = true;
  bool _checkingConnectivity = true;

  @override
  void initState() {
    super.initState();
    _checkInternet();
  }

  Future<void> _checkInternet() async {
    setState(() => _checkingConnectivity = true);
    final online = await ref.read(supabaseServiceProvider).hasInternet();
    if (mounted) {
      setState(() {
        _isOnline = online;
        _checkingConnectivity = false;
      });
    }
  }

  @override
  void dispose() {
    ref.read(aiProvider.notifier).reset();
    super.dispose();
  }

  Future<void> _run(AIAction action) async {
    final online = await ref.read(supabaseServiceProvider).hasInternet();
    if (!online) {
      setState(() => _isOnline = false);
      return;
    }
    await ref.read(aiProvider.notifier).run(
          action: action,
          title: widget.entryTitle,
          content: widget.entryContent,
        );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Copied to clipboard 📋',
            style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aiState = ref.watch(aiProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
        ),
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            const Text(
              'AI Assistant',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          if (aiState.hasResult)
            TextButton(
              onPressed: () => ref.read(aiProvider.notifier).reset(),
              child: const Text(
                'Try another',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary),
              ),
            ),
        ],
      ),
      body: _checkingConnectivity
          ? const Center(child: CircularProgressIndicator())
          : !_isOnline
              ? _ErrorView(
                  key: const ValueKey('offline_error'),
                  isDark: isDark,
                  message: 'AI Assistant features require an active internet connection. Please connect to the internet to use AI tools.',
                  onRetry: _checkInternet,
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: switch (aiState.status) {
                    AIStatus.idle => _ActionPicker(
                        key: const ValueKey('picker'),
                        isDark: isDark,
                        entryTitle: widget.entryTitle,
                        entryContent: widget.entryContent,
                        onActionTap: _run,
                      ),
                    AIStatus.loading => _LoadingView(
                        key: const ValueKey('loading'),
                        isDark: isDark,
                        action: aiState.action,
                      ),
                    AIStatus.success => _ResultView(
                        key: const ValueKey('result'),
                        isDark: isDark,
                        action: aiState.action!,
                        result: aiState.result!,
                        onCopy: () => _copyToClipboard(aiState.result!),
                        onApply: widget.onApplyToEditor != null
                            ? () {
                                widget.onApplyToEditor!(aiState.result!, aiState.action!);
                                Navigator.of(context).pop();
                              }
                            : null,
                      ),
                    AIStatus.error => _ErrorView(
                        key: const ValueKey('error'),
                        isDark: isDark,
                        message: aiState.error ?? 'An unknown error occurred.',
                        onRetry: () => ref.read(aiProvider.notifier).reset(),
                      ),
                  },
                ),
    );
  }
}

// ─── Action Picker ────────────────────────────────────────────────────────────

class _ActionPicker extends StatelessWidget {
  const _ActionPicker({
    super.key,
    required this.isDark,
    required this.entryTitle,
    required this.entryContent,
    required this.onActionTap,
  });

  final bool isDark;
  final String entryTitle;
  final String entryContent;
  final void Function(AIAction) onActionTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        // ── Entry preview ──────────────────────────────────────────────
        _EntryPreviewCard(
          isDark: isDark,
          title: entryTitle,
          content: entryContent,
        ).animate().fadeIn(duration: 300.ms),

        const SizedBox(height: 20),

        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            'WHAT WOULD YOU LIKE TO DO?',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // ── Action cards ───────────────────────────────────────────────
        ...AIAction.values.asMap().entries.map((e) {
          final idx = e.key;
          final action = e.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ActionCard(
              action: action,
              isDark: isDark,
              onTap: () {
                HapticFeedback.selectionClick();
                onActionTap(action);
              },
            )
                .animate()
                .fadeIn(delay: Duration(milliseconds: 60 + idx * 55), duration: 350.ms)
                .slideY(
                    begin: 0.08,
                    end: 0,
                    delay: Duration(milliseconds: 60 + idx * 55),
                    duration: 350.ms,
                    curve: Curves.easeOut),
          );
        }),
      ],
    );
  }
}

class _EntryPreviewCard extends StatelessWidget {
  const _EntryPreviewCard({
    required this.isDark,
    required this.title,
    required this.content,
  });

  final bool isDark;
  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    final hasTitle = title.trim().isNotEmpty;
    final preview = content.trim().isEmpty
        ? 'No content yet…'
        : content.trim().length > 160
            ? '${content.trim().substring(0, 160)}…'
            : content.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF6366F1).withAlpha(isDark ? 40 : 20),
            const Color(0xFFA855F7).withAlpha(isDark ? 30 : 15),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6366F1).withAlpha(isDark ? 80 : 50),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.article_outlined,
                size: 14,
                color: const Color(0xFF6366F1).withAlpha(200),
              ),
              const SizedBox(width: 6),
              Text(
                'Entry Preview',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF6366F1).withAlpha(200),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasTitle)
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
          if (hasTitle) const SizedBox(height: 4),
          Text(
            preview,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.action,
    required this.isDark,
    required this.onTap,
  });

  final AIAction action;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = action.color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(isDark ? 50 : 30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(action.icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),

              // Label + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.label,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      action.description,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: color.withAlpha(isDark ? 180 : 150),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Loading View ─────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key, required this.isDark, required this.action});

  final bool isDark;
  final AIAction? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated sparkle logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withAlpha(80),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 36,
              ),
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 1200.ms, color: Colors.white.withAlpha(80))
                .then()
                .shake(duration: 600.ms, hz: 2, rotation: 0.02),
            const SizedBox(height: 28),
            Text(
              action != null ? '${action!.emoji} ${action!.label}…' : 'Processing…',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 10),
            Text(
              'The AI is reading your entry.\nThis may take a few seconds.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                height: 1.6,
              ),
            ).animate().fadeIn(delay: 350.ms),
            const SizedBox(height: 32),
            const LinearProgressIndicator(
              color: Color(0xFF6366F1),
              backgroundColor: Colors.transparent,
              minHeight: 3,
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 900.ms),
          ],
        ),
      ),
    );
  }
}

// ─── Result View ──────────────────────────────────────────────────────────────

class _ResultView extends StatelessWidget {
  const _ResultView({
    super.key,
    required this.isDark,
    required this.action,
    required this.result,
    required this.onCopy,
    this.onApply,
  });

  final bool isDark;
  final AIAction action;
  final String result;
  final VoidCallback onCopy;

  /// When non-null, shows "Apply to Editor" button.
  /// Original entry is NEVER modified automatically.
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Result header ──────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: action.color.withAlpha(isDark ? 40 : 22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: action.color.withAlpha(isDark ? 80 : 50),
            ),
          ),
          child: Row(
            children: [
              Icon(action.icon, color: action.color, size: 18),
              const SizedBox(width: 8),
              Text(
                action.label,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: action.color,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(isDark ? 50 : 30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '✓ Ready',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 300.ms),

        const SizedBox(height: 12),

        // ── Result text ────────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                ),
              ),
              child: SelectableText(
                result,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  height: 1.75,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
        ),

        const SizedBox(height: 12),

        // ── Action buttons ─────────────────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, MediaQuery.paddingOf(context).bottom + 16),
          child: Row(
            children: [
              // Copy button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text(
                    'Copy',
                    style: TextStyle(
                        fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                    side: BorderSide(
                      color: isDark
                          ? AppColors.dividerDark
                          : AppColors.dividerLight,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

              // Apply to Editor button (only when called from editor)
              if (onApply != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _ApplyButton(onApply: onApply!),
                ),
              ],
            ],
          ),
        ).animate().fadeIn(delay: 200.ms, duration: 350.ms),
      ],
    );
  }
}

class _ApplyButton extends StatelessWidget {
  const _ApplyButton({required this.onApply});
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        // Confirmation dialog — making it crystal clear this replaces content
        showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Apply to Editor?',
              style: TextStyle(
                  fontFamily: 'Nunito', fontWeight: FontWeight.w800),
            ),
            content: const Text(
              'This will replace the current text in the editor. Your original entry has NOT been saved yet — you can still discard the change.\n\nDo you want to continue?',
              style: TextStyle(fontFamily: 'Nunito', fontSize: 14, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel',
                    style: TextStyle(fontFamily: 'Nunito')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Apply',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ).then((confirmed) {
          if (confirmed == true) onApply();
        });
      },
      icon: const Icon(Icons.auto_awesome_rounded, size: 16),
      label: const Text(
        'Apply to Editor',
        style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

// ─── Error View ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    super.key,
    required this.isDark,
    required this.message,
    required this.onRetry,
  });

  final bool isDark;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.error.withAlpha(isDark ? 40 : 22),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.error_outline_rounded,
                  color: AppColors.error, size: 36),
            ).animate().scale(duration: 400.ms, curve: Curves.easeOut),
            const SizedBox(height: 20),
            const Text(
              'Something went wrong',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w800),
            ).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                height: 1.6,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ).animate().fadeIn(delay: 180.ms),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text(
                'Back to Actions',
                style: TextStyle(
                    fontFamily: 'Nunito', fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ).animate().fadeIn(delay: 250.ms),
          ],
        ),
      ),
    );
  }
}
