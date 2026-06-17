import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/entities/book_entity.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/entry_block.dart';
import 'package:my_listener/presentation/providers/entry_provider.dart';
import 'package:my_listener/presentation/providers/book_provider.dart';
import 'package:my_listener/presentation/screens/settings/pdf_preview_screen.dart';
import 'package:my_listener/data/repositories/entry_repository_impl.dart';

enum ExportType { all, selected, dateRange, book }

class ExportImportScreen extends ConsumerStatefulWidget {
  const ExportImportScreen({super.key});

  @override
  ConsumerState<ExportImportScreen> createState() => _ExportImportScreenState();
}

class _ExportImportScreenState extends ConsumerState<ExportImportScreen> {
  final _importController = TextEditingController();
  final _pdfTitleController = TextEditingController(text: 'My Reflections');
  
  String _exportedJson = '';
  bool _isBusy = false;
  
  ExportType _pdfExportType = ExportType.all;
  DateTimeRange? _selectedDateRange;
  BookEntity? _selectedBook;
  Set<int> _selectedEntryIds = {};

  @override
  void dispose() {
    _importController.dispose();
    _pdfTitleController.dispose();
    super.dispose();
  }

  void _exportData() async {
    setState(() => _isBusy = true);
    try {
      final repo = ref.read(entryRepositoryProvider);
      final entries = await repo.getAllEntries();

      final exportList = entries.map((e) {
        return {
          'title': e.title,
          'content': e.content,
          'mood': e.mood?.name,
          'createdAt': e.createdAt.toIso8601String(),
        };
      }).toList();

      final jsonStr = const JsonEncoder.withIndent('  ').convert(exportList);
      setState(() {
        _exportedJson = jsonStr;
        _isBusy = false;
      });

      HapticFeedback.heavyImpact();
    } catch (e) {
      setState(() => _isBusy = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _importData() async {
    final rawText = _importController.text.trim();
    if (rawText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please paste a backup JSON string first.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        title: const Text('Restore Backup', style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
        content: const Text('This will import all entries from the pasted backup. Existing entries will not be deleted. Continue?', style: TextStyle(color: Colors.white70, fontFamily: 'Nunito')),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          TextButton(
            child: const Text('Restore', style: TextStyle(color: AppColors.primary, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isBusy = true);
    try {
      final List<dynamic> decoded = json.decode(rawText);
      final repo = ref.read(entryRepositoryProvider);

      int importedCount = 0;
      for (final item in decoded) {
        final title = item['title'] as String? ?? '';
        final content = item['content'] as String? ?? '';
        final moodStr = item['mood'] as String?;
        final dateStr = item['createdAt'] as String?;

        Mood? mood;
        if (moodStr != null) {
          try {
            mood = Mood.values.firstWhere((m) => m.name == moodStr);
          } catch (_) {}
        }

        final createdAt = dateStr != null ? DateTime.tryParse(dateStr) : null;

        await repo.createEntry(
          title: title,
          content: content,
          mood: mood,
          createdAt: createdAt,
        );
        importedCount++;
      }

      // Refresh list
      ref.invalidate(entriesStreamProvider);
      _importController.clear();
      setState(() => _isBusy = false);
      HapticFeedback.heavyImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully imported $importedCount entries! 🎉'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      setState(() => _isBusy = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: invalid backup format. ($e)'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _pickSelectedEntries() async {
    final repo = ref.read(entryRepositoryProvider);
    final allEntries = await repo.getAllEntries();
    if (allEntries.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You don\'t have any diary entries to select.')),
        );
      }
      return;
    }

    if (mounted) {
      final selected = await showDialog<Set<int>>(
        context: context,
        builder: (_) => _EntrySelectionDialog(
          entries: allEntries,
          initialSelected: _selectedEntryIds,
        ),
      );
      if (selected != null) {
        setState(() {
          _selectedEntryIds = selected;
        });
      }
    }
  }

  void _pickDateRange() async {
    final now = DateTime.now();
    final firstEntryDate = DateTime(2020);
    final initialRange = _selectedDateRange ?? DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstEntryDate,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: initialRange,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: isDark
              ? ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: AppColors.primary,
                    onPrimary: Colors.white,
                    surface: AppColors.backgroundDark,
                    onSurface: Colors.white,
                  ),
                )
              : ThemeData.light().copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: AppColors.primary,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Colors.black,
                  ),
                ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  Future<List<EntryEntity>> _resolveBookToEntries(BookEntity book) async {
    final entryRepo = ref.read(entryRepositoryProvider);
    final List<EntryEntity> resolved = [];
    
    final chapters = List<BookChapterEntity>.from(book.chapters)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
      
    for (final ch in chapters) {
      if (ch.originalEntryId != null) {
        final entry = await entryRepo.getEntryById(ch.originalEntryId!);
        if (entry != null) {
          resolved.add(entry.copyWith(
            title: ch.title,
            content: ch.content,
          ));
          continue;
        }
      }
      
      resolved.add(EntryEntity(
        id: -ch.id,
        title: ch.title,
        content: EntryBlock.toJsonList([TextBlock(id: 'txt_${ch.id}', text: ch.content)]),
        createdAt: book.createdAt,
        updatedAt: book.createdAt,
      ));
    }
    return resolved;
  }

  Future<void> _generatePdfExport() async {
    final title = _pdfTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a book title for the cover page.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isBusy = true);

    try {
      final repo = ref.read(entryRepositoryProvider);
      List<EntryEntity> entries = [];

      switch (_pdfExportType) {
        case ExportType.all:
          final all = await repo.getAllEntries();
          entries = List<EntryEntity>.from(all)..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          break;
        case ExportType.selected:
          if (_selectedEntryIds.isEmpty) {
            throw 'Please select at least one entry to export.';
          }
          final all = await repo.getAllEntries();
          final filtered = all.where((e) => _selectedEntryIds.contains(e.id)).toList();
          entries = List<EntryEntity>.from(filtered)..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          break;
        case ExportType.dateRange:
          if (_selectedDateRange == null) {
            throw 'Please select a date range.';
          }
          final all = await repo.getAllEntries();
          final filtered = all.where((e) {
            return e.createdAt.isAfter(_selectedDateRange!.start.subtract(const Duration(seconds: 1))) &&
                   e.createdAt.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
          }).toList();
          entries = List<EntryEntity>.from(filtered)..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          break;
        case ExportType.book:
          if (_selectedBook == null) {
            throw 'Please select a compiled book.';
          }
          entries = await _resolveBookToEntries(_selectedBook!);
          break;
      }

      setState(() => _isBusy = false);

      if (entries.isEmpty) {
        throw 'No entries found matching the criteria.';
      }

      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              entries: entries,
              bookTitle: title,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isBusy = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Export & Import',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isBusy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Export Card
                Card(
                  color: customTheme.cardBg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: customTheme.cardBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.upload_rounded, color: customTheme.primary, size: 28),
                            const SizedBox(width: 12),
                            Text(
                              'Export Diary Entries',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: customTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Export all your entries to a portable JSON backup. You can copy it to save it in a safe place.',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: customTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _exportData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: customTheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text('Generate Backup JSON', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                        if (_exportedJson.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            height: 120,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.black.withAlpha(64) : Colors.grey.withAlpha(20),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: customTheme.cardBorder),
                            ),
                            child: SingleChildScrollView(
                              child: SelectableText(
                                _exportedJson,
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _exportedJson));
                              HapticFeedback.lightImpact();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Backup JSON copied to clipboard! 📋')),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy to Clipboard', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white10,
                              foregroundColor: customTheme.textPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // PDF Export Card
                Card(
                  color: customTheme.cardBg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: customTheme.cardBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.picture_as_pdf_rounded, color: customTheme.primary, size: 28),
                            const SizedBox(width: 12),
                            Text(
                              'Book-Style PDF Export',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: customTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Convert your diary entries into a beautiful, professional book-style PDF with table of contents and cover page.',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: customTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Title Field
                        TextField(
                          controller: _pdfTitleController,
                          style: TextStyle(fontFamily: 'Nunito', fontSize: 14, color: customTheme.textPrimary),
                          decoration: InputDecoration(
                            labelText: 'Book Title (for cover page)',
                            labelStyle: TextStyle(fontFamily: 'Nunito', color: customTheme.textSecondary),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: customTheme.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: customTheme.cardBorder),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'EXPORT RANGE',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: customTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Radio Tiles
                        RadioListTile<ExportType>(
                          value: ExportType.all,
                          groupValue: _pdfExportType,
                          title: const Text('All Entries', style: TextStyle(fontFamily: 'Nunito', fontSize: 13.5)),
                          activeColor: customTheme.primary,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) setState(() => _pdfExportType = val);
                          },
                        ),
                        RadioListTile<ExportType>(
                          value: ExportType.selected,
                          groupValue: _pdfExportType,
                          title: const Text('Selected Entries', style: TextStyle(fontFamily: 'Nunito', fontSize: 13.5)),
                          activeColor: customTheme.primary,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _pdfExportType = val);
                              _pickSelectedEntries();
                            }
                          },
                        ),
                        if (_pdfExportType == ExportType.selected) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 32, bottom: 8),
                            child: OutlinedButton.icon(
                              onPressed: _pickSelectedEntries,
                              icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
                              label: Text(
                                _selectedEntryIds.isEmpty
                                    ? 'Select Entries'
                                    : '${_selectedEntryIds.length} Selected',
                                style: const TextStyle(fontFamily: 'Nunito', fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                side: BorderSide(color: customTheme.primary),
                                foregroundColor: customTheme.primary,
                              ),
                            ),
                          ),
                        ],
                        RadioListTile<ExportType>(
                          value: ExportType.dateRange,
                          groupValue: _pdfExportType,
                          title: const Text('Export By Date Range', style: TextStyle(fontFamily: 'Nunito', fontSize: 13.5)),
                          activeColor: customTheme.primary,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _pdfExportType = val);
                              _pickDateRange();
                            }
                          },
                        ),
                        if (_pdfExportType == ExportType.dateRange) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 32, bottom: 8),
                            child: OutlinedButton.icon(
                              onPressed: _pickDateRange,
                              icon: const Icon(Icons.date_range_rounded, size: 18),
                              label: Text(
                                _selectedDateRange == null
                                    ? 'Choose Date Range'
                                    : '${DateFormat('MMM d, y').format(_selectedDateRange!.start)} - ${DateFormat('MMM d, y').format(_selectedDateRange!.end)}',
                                style: const TextStyle(fontFamily: 'Nunito', fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                side: BorderSide(color: customTheme.primary),
                                foregroundColor: customTheme.primary,
                              ),
                            ),
                          ),
                        ],
                        RadioListTile<ExportType>(
                          value: ExportType.book,
                          groupValue: _pdfExportType,
                          title: const Text('Export By Compiled Book/Journal', style: TextStyle(fontFamily: 'Nunito', fontSize: 13.5)),
                          activeColor: customTheme.primary,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) setState(() => _pdfExportType = val);
                          },
                        ),
                        if (_pdfExportType == ExportType.book) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 32, bottom: 8, right: 16),
                            child: ref.watch(booksStreamProvider).when(
                                  loading: () => const Center(child: CircularProgressIndicator()),
                                  error: (err, _) => Text('Error loading books: $err'),
                                  data: (books) {
                                    if (books.isEmpty) {
                                      return Text(
                                        'No compiled books found.\nGo to Book tab to create a book first.',
                                        style: TextStyle(fontFamily: 'Nunito', fontSize: 12, color: Colors.orange.shade800),
                                      );
                                    }
                                    if (_selectedBook == null || !books.any((b) => b.id == _selectedBook!.id)) {
                                      _selectedBook = books.first;
                                    }
                                    return DropdownButtonFormField<BookEntity>(
                                      value: books.firstWhere((b) => b.id == _selectedBook!.id),
                                      decoration: InputDecoration(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      items: books.map((b) {
                                        return DropdownMenuItem<BookEntity>(
                                          value: b,
                                          child: Text(b.title, style: const TextStyle(fontFamily: 'Nunito', fontSize: 13)),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedBook = val;
                                        });
                                      },
                                    );
                                  },
                                ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _generatePdfExport,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: customTheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text('Generate Book PDF', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Import Card
                Card(
                  color: customTheme.cardBg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: customTheme.cardBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.download_rounded, color: customTheme.primary, size: 28),
                            const SizedBox(width: 12),
                            Text(
                              'Import Diary Entries',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: customTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Paste your previously exported backup JSON string below to restore your entries.',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: customTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _importController,
                          maxLines: 4,
                          style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: customTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Paste backup JSON here...',
                            hintStyle: const TextStyle(color: Colors.white30),
                            fillColor: isDark ? Colors.black.withAlpha(64) : Colors.grey.withAlpha(20),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: customTheme.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: customTheme.cardBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: customTheme.primary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _importData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: customTheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text('Restore Backup', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _EntrySelectionDialog extends StatefulWidget {
  const _EntrySelectionDialog({
    required this.entries,
    required this.initialSelected,
  });

  final List<EntryEntity> entries;
  final Set<int> initialSelected;

  @override
  State<_EntrySelectionDialog> createState() => _EntrySelectionDialogState();
}

class _EntrySelectionDialogState extends State<_EntrySelectionDialog> {
  late Set<int> _selectedIds;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.entries.where((e) {
      if (_search.isEmpty) return true;
      return e.title.toLowerCase().contains(_search.toLowerCase()) ||
          e.content.toLowerCase().contains(_search.toLowerCase());
    }).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxHeight: 500, maxWidth: 400),
        child: Column(
          children: [
            const Text(
              'Select Entries to Export',
              style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) => setState(() => _search = val),
              decoration: InputDecoration(
                hintText: 'Search...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => setState(() => _selectedIds = widget.entries.map((e) => e.id).toSet()),
                  child: const Text('Select All', style: TextStyle(fontFamily: 'Nunito')),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedIds.clear()),
                  child: const Text('Clear All', style: TextStyle(fontFamily: 'Nunito')),
                ),
              ],
            ),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, idx) {
                  final entry = filtered[idx];
                  final isSel = _selectedIds.contains(entry.id);
                  return CheckboxListTile(
                    value: isSel,
                    activeColor: AppColors.primary,
                    title: Text(
                      entry.title.isNotEmpty ? entry.title : 'Untitled Entry',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Nunito', fontSize: 13.5),
                    ),
                    subtitle: Text(
                      DateFormat('MMM d, y').format(entry.createdAt),
                      style: const TextStyle(fontFamily: 'Nunito', fontSize: 11),
                    ),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedIds.add(entry.id);
                        } else {
                          _selectedIds.remove(entry.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () => Navigator.pop(context, _selectedIds),
                  child: const Text('Save Selection', style: TextStyle(fontFamily: 'Nunito', color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
