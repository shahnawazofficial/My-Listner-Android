import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';

class HelpCenterScreen extends ConsumerWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final faqs = [
      _FaqItem(
        question: 'Is my diary data secure?',
        answer: 'Yes! All diary entries, pictures, and voice recordings are stored 100% locally on your device. We do not upload your private journals to any external server.',
      ),
      _FaqItem(
        question: 'How do I backup/restore my journals?',
        answer: 'Open the left sliding drawer or go to Settings -> Export & Import. Tap "Generate Backup JSON" to create a backup text, then copy and save it somewhere safe. To restore, paste the backup text and tap "Restore Backup".',
      ),
      _FaqItem(
        question: 'How can I lock my diary?',
        answer: 'Go to Settings -> Diary Lock (or Drawer -> Diary Lock). Enable "PIN Lock" and choose a 4-digit PIN. Once configured, you can also toggle "Biometric Unlock" to use fingerprint/face recognition.',
      ),
      _FaqItem(
        question: 'How do I add home screen widgets?',
        answer: 'Long press an empty space on your phone home screen, choose Widgets, locate "MY Listener", and drag it onto your layout. Tap the emoji directly on the widget to instantly log your mood.',
      ),
      _FaqItem(
        question: 'Can I change formatting inside entries?',
        answer: 'Yes! When creating or editing an entry, tap the "T" format button in the bottom floating toolbar to insert Markdown-like markers for bold, italic, or custom lists.',
      ),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Help Center',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: faqs.length,
        itemBuilder: (context, index) {
          final item = faqs[index];

          return Card(
            color: customTheme.cardBg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: customTheme.cardBorder),
            ),
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              title: Text(
                item.question,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w700,
                  color: customTheme.textPrimary,
                ),
              ),
              iconColor: customTheme.primary,
              collapsedIconColor: customTheme.textSecondary,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(
                    item.answer,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: customTheme.textSecondary,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FaqItem {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});
}
