import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/core/services/pdf_export_service.dart';

class PdfPreviewScreen extends ConsumerWidget {
  const PdfPreviewScreen({
    super.key,
    required this.entries,
    required this.bookTitle,
  });

  final List<EntryEntity> entries;
  final String bookTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Clean filename following user format: BookTitle_Year.pdf
    final cleanTitle = bookTitle
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final year = DateTime.now().year;
    final pdfFileName = '${cleanTitle}_$year.pdf';

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFFBFAFF),
      appBar: AppBar(
        title: const Text(
          'Book PDF Preview',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PdfPreview(
        build: (format) => PdfExportService.generateBookPdf(
          entries: entries,
          bookTitle: bookTitle,
          ref: ref,
        ),
        pdfFileName: pdfFileName,
        canDebug: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        allowPrinting: true,
        allowSharing: true,
        loadingWidget: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                'Compiling Classic Book PDF...',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: customTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          PdfPreviewAction(
            icon: const Icon(Icons.check_circle_outline_rounded),
            onPressed: (context, layout, format) {
              HapticFeedback.lightImpact();
              Navigator.of(context).pop(true);
            },
          ),
        ],
      ),
    );
  }
}
