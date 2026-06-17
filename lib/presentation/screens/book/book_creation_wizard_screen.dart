import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/entry_provider.dart';
import 'package:my_listener/presentation/providers/book_provider.dart';
import 'package:my_listener/presentation/providers/ai_provider.dart';
import 'package:my_listener/presentation/screens/book/book_detail_screen.dart';

class BookCreationWizardScreen extends ConsumerStatefulWidget {
  const BookCreationWizardScreen({super.key});

  @override
  ConsumerState<BookCreationWizardScreen> createState() => _BookCreationWizardScreenState();
}

class _BookCreationWizardScreenState extends ConsumerState<BookCreationWizardScreen> {
  int _currentStep = 0;
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Start fresh
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(selectedEntriesProvider.notifier).state = {};
      ref.read(bookGeneratorProvider.notifier).reset();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _generate() async {
    final selectedIds = ref.read(selectedEntriesProvider);
    final entriesAsync = ref.read(entriesStreamProvider);
    
    final allEntries = entriesAsync.valueOrNull ?? [];
    // Filter selected entries and reverse them so they generate in chronological order (oldest first)
    final selectedEntries = allEntries
        .where((e) => selectedIds.contains(e.id))
        .toList()
        .reversed
        .toList();

    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a book title.',
              style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600)),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() {
      _currentStep = 2; // move to generation screen
    });

    await ref.read(bookGeneratorProvider.notifier).generateBook(
          title: _titleController.text.trim(),
          description: _descController.text.trim().isNotEmpty ? _descController.text.trim() : null,
          entries: selectedEntries,
        );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final generatorState = ref.watch(bookGeneratorProvider);

    // Listen to generator state to auto-navigate to detail on success
    ref.listen<BookGeneratorState>(bookGeneratorProvider, (prev, next) {
      if (next.status == BookGeneratorStatus.success && next.generatedBookId != null) {
        // Pop wizard and open detail
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BookDetailScreen(bookId: next.generatedBookId!),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFFBFAFF),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (_currentStep > 0 && _currentStep < 2) {
              setState(() => _currentStep--);
            } else {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        title: Text(
          _currentStep == 0
              ? 'Select Entries (1/2)'
              : _currentStep == 1
                  ? 'Book Details (2/2)'
                  : 'Generating Book',
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_currentStep) {
          0 => _StepSelectEntries(
              key: const ValueKey('step0'),
              searchController: _searchController,
              searchQuery: _searchQuery,
              onSearchChanged: (val) => setState(() => _searchQuery = val),
              isDark: isDark,
              onNext: () {
                final selectedIds = ref.read(selectedEntriesProvider);
                if (selectedIds.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Please select at least one entry.',
                          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600)),
                      backgroundColor: AppColors.error,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                  return;
                }
                setState(() => _currentStep = 1);
              },
            ),
          1 => _StepBookDetails(
              key: const ValueKey('step1'),
              titleCtrl: _titleController,
              descCtrl: _descController,
              isDark: isDark,
              onGenerate: _generate,
            ),
          _ => _StepGenerating(
              key: const ValueKey('step2'),
              state: generatorState,
              isDark: isDark,
              onBack: () {
                setState(() {
                  _currentStep = 1;
                });
                ref.read(bookGeneratorProvider.notifier).reset();
              },
            ),
        },
      ),
    );
  }
}

// ─── Step 1: Select Entries ───────────────────────────────────────────────────

class _StepSelectEntries extends ConsumerWidget {
  const _StepSelectEntries({
    super.key,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.isDark,
    required this.onNext,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final bool isDark;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(entriesStreamProvider);
    final selectedIds = ref.watch(selectedEntriesProvider);

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            decoration: InputDecoration(
              hintText: 'Search entries...',
              hintStyle: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                ),
              ),
            ),
          ),
        ),

        // Select actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: entriesAsync.maybeWhen(
            data: (entries) => Row(
              children: [
                Text(
                  '${selectedIds.length} selected',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Color(0xFFF97316),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    ref.read(selectedEntriesProvider.notifier).state =
                        entries.map((e) => e.id).toSet();
                  },
                  child: const Text('Select All', style: TextStyle(fontFamily: 'Nunito', fontSize: 13)),
                ),
                TextButton(
                  onPressed: () {
                    ref.read(selectedEntriesProvider.notifier).state = {};
                  },
                  child: const Text('Clear All', style: TextStyle(fontFamily: 'Nunito', fontSize: 13)),
                ),
              ],
            ),
            orElse: () => const SizedBox(),
          ),
        ),

        // List
        Expanded(
          child: entriesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (entries) {
              final filtered = entries.where((e) {
                if (searchQuery.isEmpty) return true;
                return e.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                    e.content.toLowerCase().contains(searchQuery.toLowerCase());
              }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    searchQuery.isEmpty ? 'No entries found.' : 'No matching entries.',
                    style: const TextStyle(fontFamily: 'Nunito', fontSize: 14),
                  ),
                );
              }

              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: filtered.length,
                itemBuilder: (context, idx) {
                  final entry = filtered[idx];
                  final isSelected = selectedIds.contains(entry.id);
                  final dateStr = DateFormat('MMM d, y').format(entry.createdAt);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 0,
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFFF97316)
                            : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: CheckboxListTile(
                      value: isSelected,
                      onChanged: (checked) {
                        final set = Set<int>.from(ref.read(selectedEntriesProvider));
                        if (checked == true) {
                          set.add(entry.id);
                        } else {
                          set.remove(entry.id);
                        }
                        ref.read(selectedEntriesProvider.notifier).state = set;
                      },
                      activeColor: const Color(0xFFF97316),
                      checkboxShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      title: Text(
                        entry.title.trim().isNotEmpty ? entry.title : 'Untitled Entry',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                      subtitle: Row(
                        children: [
                          if (entry.mood != null) ...[
                            Text(entry.mood!.emoji),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            dateStr,
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.5,
                              color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),

        // Next button
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.paddingOf(context).bottom + 16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text(
                'Next Step',
                style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Step 2: Book Details ─────────────────────────────────────────────────────

class _StepBookDetails extends ConsumerWidget {
  const _StepBookDetails({
    super.key,
    required this.titleCtrl,
    required this.descCtrl,
    required this.isDark,
    required this.onGenerate,
  });

  final TextEditingController titleCtrl;
  final TextEditingController descCtrl;
  final bool isDark;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIds = ref.watch(selectedEntriesProvider);
    final providerAsync = ref.watch(aiProviderTypeProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selected items badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF97316).withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Selected Entries: ${selectedIds.length}',
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Color(0xFFF97316),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Title label
          const Text(
            'BOOK TITLE',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: titleCtrl,
            style: const TextStyle(fontFamily: 'Nunito', fontSize: 15),
            decoration: InputDecoration(
              hintText: 'e.g. My Reflections 2026',
              filled: true,
              fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Description label
          const Text(
            'DESCRIPTION (OPTIONAL)',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: descCtrl,
            style: const TextStyle(fontFamily: 'Nunito', fontSize: 14),
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'e.g. A collection of thoughts on personal growth, challenges, and memories.',
              filled: true,
              fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Active AI Provider information
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: providerAsync.maybeWhen(
                    data: (provider) => Text(
                      'AI Configuration:\nThis book will be generated using the configured ${provider.label} settings.',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12.5,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        height: 1.4,
                      ),
                    ),
                    orElse: () => const Text(
                      'AI Configuration:\nLoading active provider keys...',
                      style: TextStyle(fontFamily: 'Nunito', fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          // Action button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onGenerate,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Generate Chapters',
                    style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 15),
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

// ─── Step 3: Generating ───────────────────────────────────────────────────────

class _StepGenerating extends StatelessWidget {
  const _StepGenerating({
    super.key,
    required this.state,
    required this.isDark,
    required this.onBack,
  });

  final BookGeneratorState state;
  final bool isDark;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    if (state.status == BookGeneratorStatus.error) {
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
                child: const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 36),
              ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 24),
              const Text(
                'Generation Failed',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                state.errorMessage ?? 'An unknown error occurred.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text(
                  'Back to Details',
                  style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Shimmering animated icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEAB308), Color(0xFFF97316)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF97316).withAlpha(80),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_stories_rounded,
                color: Colors.white,
                size: 36,
              ),
            )
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 1200.ms, color: Colors.white.withAlpha(80))
                .then()
                .shake(duration: 600.ms, hz: 1.5, rotation: 0.02),
            const SizedBox(height: 32),

            const Text(
              'Crafting Your Book...',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),

            Text(
              state.progressMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 200,
                height: 6,
                child: LinearProgressIndicator(
                  value: state.progress,
                  color: const Color(0xFFF97316),
                  backgroundColor: isDark ? AppColors.cardDark : Colors.grey.shade200,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${(state.progress * 100).toInt()}% complete',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
