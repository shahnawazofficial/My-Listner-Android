import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/domain/entities/book_entity.dart';
import 'package:my_listener/presentation/providers/book_provider.dart';
import 'package:my_listener/data/repositories/book_repository_impl.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final int bookId;

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<BookChapterEntity> _localChapters = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _deleteBook() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Book',
            style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to delete this book? This cannot be undone.',
            style: TextStyle(fontFamily: 'Nunito')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete',
                style: TextStyle(fontFamily: 'Nunito', color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(bookRepositoryProvider).deleteBook(widget.bookId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _editChapter(BookChapterEntity chapter) {
    final titleCtrl = TextEditingController(text: chapter.title);
    final contentCtrl = TextEditingController(text: chapter.content);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Chapter',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 15),
                  decoration: const InputDecoration(labelText: 'Chapter Title'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contentCtrl,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, height: 1.5),
                  maxLines: 8,
                  decoration: const InputDecoration(labelText: 'Content'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) return;
                      await ref.read(chapterManagerProvider).updateChapterTitleAndContent(
                            id: chapter.id,
                            title: titleCtrl.text.trim(),
                            content: contentCtrl.text.trim(),
                            orderIndex: chapter.orderIndex,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        ref.invalidate(bookDetailProvider(widget.bookId));
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    child: const Text('Save Changes',
                        style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _addCustomChapter(int nextOrderIndex) {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Custom Chapter',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 15),
                  decoration: const InputDecoration(
                    labelText: 'Chapter Title',
                    hintText: 'e.g. Introduction or Epilogue',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contentCtrl,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, height: 1.5),
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Content',
                    hintText: 'Write your chapter content here...',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) return;
                      await ref.read(chapterManagerProvider).addCustomChapter(
                            bookId: widget.bookId,
                            title: titleCtrl.text.trim(),
                            content: contentCtrl.text.trim(),
                            orderIndex: nextOrderIndex,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        ref.invalidate(bookDetailProvider(widget.bookId));
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF97316)),
                    child: const Text('Add Chapter',
                        style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookAsync = ref.watch(bookDetailProvider(widget.bookId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return bookAsync.when(
      loading: () => Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFFBFAFF),
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          title: const Text('Loading...'),
        ),
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          title: const Text('Error'),
        ),
        body: Center(child: Text('Error: $e')),
      ),
      data: (book) {
        if (book == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              ),
              title: const Text('Book Not Found'),
            ),
            body: const Center(child: Text('Book was not found.')),
          );
        }

        // Copy chapters locally to allow reordering
        _localChapters = List.from(book.chapters);

        return Scaffold(
          backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFFBFAFF),
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
            title: Text(
              book.title,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            actions: [
              IconButton(
                onPressed: _deleteBook,
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                tooltip: 'Delete book',
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 13.5),
              unselectedLabelStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, fontSize: 13.5),
              tabs: const [
                Tab(text: 'Book Preview'),
                Tab(text: 'Organize'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _BookPreviewTab(book: book, isDark: isDark),
              _BookOrganizeTab(
                chapters: _localChapters,
                isDark: isDark,
                onReorder: (oldIndex, newIndex) async {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = _localChapters.removeAt(oldIndex);
                  _localChapters.insert(newIndex, item);
                  await ref.read(chapterManagerProvider).reorderChapters(book.id, _localChapters);
                  ref.invalidate(bookDetailProvider(widget.bookId));
                },
                onEdit: _editChapter,
                onDelete: (chId) async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      title: const Text('Delete Chapter', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
                      content: const Text('Are you sure you want to delete this chapter?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                          child: const Text('Delete', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref.read(chapterManagerProvider).deleteChapter(chId);
                    ref.invalidate(bookDetailProvider(widget.bookId));
                  }
                },
                onAdd: () => _addCustomChapter(book.chapters.length),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Preview Tab (e-reader layout) ───────────────────────────────────────────

class _BookPreviewTab extends StatelessWidget {
  const _BookPreviewTab({required this.book, required this.isDark});
  final BookEntity book;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 📖 Book Cover Card (Premium Digital look)
          Center(
            child: Container(
              width: 150,
              height: 210,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEAB308), Color(0xFFF97316)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(isDark ? 80 : 30),
                    blurRadius: 16,
                    offset: const Offset(4, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 36),
                    const SizedBox(height: 12),
                    Text(
                      book.title,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                    if (book.description != null && book.description!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        book.description!,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w500,
                          fontSize: 9.5,
                          color: Colors.white.withAlpha(200),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),

          // 📜 Table of Contents Header
          const Text(
            'Table of Contents',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 8),

          // Table of Contents list
          if (book.chapters.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No chapters generated. Go to "Organize" to add chapters.',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13.5,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ),
          ...book.chapters.asMap().entries.map((e) {
            final idx = e.key;
            final ch = e.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Row(
                children: [
                  Text(
                    'Chapter ${idx + 1}',
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF97316),
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ch.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 24),

          // 📖 Full Chapters Content
          ...book.chapters.asMap().entries.map((e) {
            final idx = e.key;
            final ch = e.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 40.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'CHAPTER ${idx + 1}',
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: Color(0xFFF97316),
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ch.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    ch.content,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 14.5,
                      height: 1.8,
                      letterSpacing: 0.2,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Organize Tab ────────────────────────────────────────────────────────────

class _BookOrganizeTab extends StatelessWidget {
  const _BookOrganizeTab({
    required this.chapters,
    required this.isDark,
    required this.onReorder,
    required this.onEdit,
    required this.onDelete,
    required this.onAdd,
  });

  final List<BookChapterEntity> chapters;
  final bool isDark;
  final ReorderCallback onReorder;
  final ValueChanged<BookChapterEntity> onEdit;
  final ValueChanged<int> onDelete;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Helper text
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Icon(Icons.drag_indicator_rounded, size: 16, color: Color(0xFFF97316)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Drag & drop chapters to reorder them. Tap to edit or delete.',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12.5,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
        ),

        // List
        Expanded(
          child: chapters.isEmpty
              ? Center(
                  child: Text(
                    'No chapters. Tap + to add.',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
                    ),
                  ),
                )
              : ReorderableListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: chapters.length,
                  onReorder: onReorder,
                  itemBuilder: (context, index) {
                    final ch = chapters[index];
                    return Card(
                      key: ValueKey(ch.id),
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 0,
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                        ),
                      ),
                      child: ListTile(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onEdit(ch);
                        },
                        leading: Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316).withAlpha(20),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF97316),
                            ),
                          ),
                        ),
                        title: Text(
                          ch.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                          ),
                        ),
                        subtitle: Text(
                          ch.content.trim().length > 70
                              ? '${ch.content.trim().substring(0, 70)}...'
                              : ch.content.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                              onPressed: () => onDelete(ch.id),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              child: const Icon(Icons.drag_handle_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Add custom chapter button
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.paddingOf(context).bottom + 16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Add Custom Chapter',
                style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFF97316),
                side: const BorderSide(color: Color(0xFFF97316)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
