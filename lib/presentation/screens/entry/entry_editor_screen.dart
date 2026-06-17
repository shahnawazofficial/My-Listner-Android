import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/presentation/providers/settings_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/entry_block.dart';
import 'package:my_listener/presentation/widgets/editor/block_widgets.dart';
import 'package:my_listener/data/repositories/attachment_repository_impl.dart';
import 'package:my_listener/presentation/providers/attachment_provider.dart';
import 'package:my_listener/presentation/providers/entry_provider.dart';
import 'package:my_listener/presentation/providers/tag_provider.dart';
import 'package:my_listener/presentation/widgets/editor/editor_date_widget.dart';
import 'package:my_listener/presentation/widgets/editor/editor_toolbar.dart';
import 'package:my_listener/presentation/widgets/editor/mood_popup.dart';
import 'package:my_listener/presentation/widgets/editor/sticker_sheet.dart';
import 'package:my_listener/presentation/widgets/editor/text_format_sheet.dart';
import 'package:my_listener/presentation/widgets/editor/voice_recorder_sheet.dart';
import 'package:my_listener/presentation/screens/entry/drawing_canvas_screen.dart';

class EntryEditorScreen extends ConsumerStatefulWidget {
  const EntryEditorScreen({super.key, this.existingEntry});

  final EntryEntity? existingEntry;

  @override
  ConsumerState<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends ConsumerState<EntryEditorScreen> {
  late final TextEditingController _titleController;
  final Map<String, FocusNode> _focusNodes = {};
  String? _focusedBlockId;
  int _selectionStart = 0;
  int _selectionEnd = 0;
  int _focusedCursorOffset = 0;
  bool _isNew = true;
  bool _showMoodPopup = false;

  Color? _editorBgColor;
  int _bgColorIndex = 0;

  FocusNode _getFocusNode(String id) {
    return _focusNodes.putIfAbsent(id, () => FocusNode());
  }

  @override
  void initState() {
    super.initState();
    _isNew = widget.existingEntry == null;
    _titleController = TextEditingController(text: widget.existingEntry?.title ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(entryEditorProvider.notifier).init(
            widget.existingEntry?.id,
            existingMood: widget.existingEntry?.mood,
            existingDate: widget.existingEntry?.createdAt,
            existingTitle: widget.existingEntry?.title,
            existingContent: widget.existingEntry?.content,
          );
      if (_isNew) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            final firstBlock = ref.read(entryEditorProvider).blocks.firstOrNull;
            if (firstBlock != null) {
              _focusedBlockId = firstBlock.id;
              _getFocusNode(firstBlock.id).requestFocus();
            }
          }
        });
      }
    });

    _titleController.addListener(_onTitleChanged);
  }

  void _onTitleChanged() {
    ref.read(entryEditorProvider.notifier).updateTitle(_titleController.text);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final editorState = ref.read(entryEditorProvider);
    final hasContent = editorState.blocks.any((b) => b is TextBlock ? b.text.trim().isNotEmpty : true);

    if (title.isEmpty && !hasContent) {
      ScaffoldMessenger.of(context).showSnackBar(
        _snackBar('Nothing to save — write something first! ✏️', isError: true),
      );
      return;
    }

    final success = await ref.read(entryEditorProvider.notifier).save();

    if (!mounted) return;
    if (success) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        _snackBar(_isNew ? 'Entry saved! 🎉' : 'Entry updated ✅'),
      );
      context.pop(true);
    }
  }

  Future<int?> _ensureSavedAndGetId() async {
    final editorState = ref.read(entryEditorProvider);
    if (editorState.savedEntryId != null) return editorState.savedEntryId;

    final title = _titleController.text;
    final hasContent = editorState.blocks.any((b) => b is TextBlock ? b.text.trim().isNotEmpty : true);
    if (title.trim().isEmpty && !hasContent) {
      ScaffoldMessenger.of(context).showSnackBar(
        _snackBar('Write something first! ✏️', isError: true),
      );
      return null;
    }
    final success = await ref.read(entryEditorProvider.notifier).save();
    if (!success) return null;
    return ref.read(entryEditorProvider).savedEntryId;
  }

  void _insertBlockAtCursor(EntryBlock newBlock) {
    final editorState = ref.read(entryEditorProvider);
    final blocks = editorState.blocks;

    if (_focusedBlockId == null) {
      ref.read(entryEditorProvider.notifier).insertBlock(blocks.length, newBlock);
      return;
    }

    final index = blocks.indexWhere((b) => b.id == _focusedBlockId);
    if (index == -1) {
      ref.read(entryEditorProvider.notifier).insertBlock(blocks.length, newBlock);
      return;
    }

    final targetBlock = blocks[index];
    if (targetBlock is TextBlock) {
      final text = targetBlock.text;
      final splitIndex = math.min(_focusedCursorOffset, text.length);
      final textBefore = text.substring(0, splitIndex);
      final textAfter = text.substring(splitIndex);

      // 1. Update current TextBlock with textBefore
      ref.read(entryEditorProvider.notifier).updateBlock(targetBlock.id, targetBlock.copyWith(text: textBefore));

      // 2. Insert the media block at index + 1
      ref.read(entryEditorProvider.notifier).insertBlock(index + 1, newBlock);

      // 3. Create and insert a new TextBlock with textAfter at index + 2
      final nextBlockId = 'text_${DateTime.now().millisecondsSinceEpoch}';
      final nextTextBlock = TextBlock(id: nextBlockId, text: textAfter);
      ref.read(entryEditorProvider.notifier).insertBlock(index + 2, nextTextBlock);

      // 4. Set focus to the new TextBlock in the next frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final node = _getFocusNode(nextBlockId);
        node.requestFocus();
        _focusedBlockId = nextBlockId;
        _focusedCursorOffset = 0;
      });
    } else {
      ref.read(entryEditorProvider.notifier).insertBlock(index + 1, newBlock);
    }
  }

  // Toolbar action handlers
  void _handleToolbarAction(ToolbarAction action) async {
    final ImagePicker picker = ImagePicker();

    switch (action) {
      case ToolbarAction.background:
        setState(() {
          final customTheme = ref.read(customThemeProvider);
          final bgColors = [
            customTheme.editorBg,
            const Color(0xFF0F1A30), // Dark Navy Blue
            const Color(0xFF081C15), // Forest Green
            const Color(0xFF1F0B18), // Deep Wine
            const Color(0xFF121212), // Charcoal
            const Color(0xFF1B0F2F), // Deep Violet
          ];
          _bgColorIndex = (_bgColorIndex + 1) % bgColors.length;
          _editorBgColor = bgColors[_bgColorIndex];
        });
        HapticFeedback.lightImpact();
        break;

      case ToolbarAction.photo:
        final entryId = await _ensureSavedAndGetId();
        if (entryId == null || !mounted) return;

        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (ctx) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: const BoxDecoration(
              color: Color(0xFF0C1327),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Add Photo Attachment',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _sheetOptionBtn(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () async {
                        Navigator.pop(ctx);
                        final List<XFile> images = await picker.pickMultiImage(imageQuality: 85);
                        if (images.isNotEmpty) {
                          final attachmentRepository = ref.read(attachmentRepositoryProvider);
                          for (final img in images) {
                            final attachment = await attachmentRepository.addAttachment(
                              entryId: entryId,
                              sourcePath: img.path,
                            );
                            final imgBlock = ImageBlock(
                              id: 'image_${DateTime.now().millisecondsSinceEpoch}_${img.hashCode}',
                              fileName: attachment.fileName,
                            );
                            _insertBlockAtCursor(imgBlock);
                          }
                        }
                      },
                    ),
                    _sheetOptionBtn(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      onTap: () async {
                        Navigator.pop(ctx);
                        final XFile? image = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
                        if (image != null) {
                          final attachmentRepository = ref.read(attachmentRepositoryProvider);
                          final attachment = await attachmentRepository.addAttachment(
                            entryId: entryId,
                            sourcePath: image.path,
                          );
                          final imgBlock = ImageBlock(
                            id: 'image_${DateTime.now().millisecondsSinceEpoch}',
                            fileName: attachment.fileName,
                          );
                          _insertBlockAtCursor(imgBlock);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        break;

      case ToolbarAction.sticker:
        final sticker = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (ctx) => const StickerSheet(),
        );
        if (sticker != null) {
          final stickerBlock = StickerBlock(
            id: 'sticker_${DateTime.now().millisecondsSinceEpoch}',
            sticker: sticker,
          );
          _insertBlockAtCursor(stickerBlock);
        }
        break;

      case ToolbarAction.mood:
        setState(() {
          _showMoodPopup = !_showMoodPopup;
        });
        break;

      case ToolbarAction.textFormat:
        if (_focusedBlockId == null) return;
        final editorState = ref.read(entryEditorProvider);
        final index = editorState.blocks.indexWhere((b) => b.id == _focusedBlockId);
        if (index == -1) return;
        final targetBlock = editorState.blocks[index];
        if (targetBlock is! TextBlock) return;

        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (ctx) => TextFormatSheet(
            onFormatSelected: (openTag, closeTag) {
              final currentText = targetBlock.text;
              final start = _selectionStart == -1 ? currentText.length : _selectionStart;
              final end = _selectionEnd == -1 ? currentText.length : _selectionEnd;
              final selectedText = currentText.substring(start, end);
              final formatted = '$openTag$selectedText$closeTag';
              final newText = currentText.replaceRange(start, end, formatted);

              ref.read(entryEditorProvider.notifier).updateTextBlock(targetBlock.id, newText);
            },
          ),
        );
        break;

      case ToolbarAction.bulletList:
        if (_focusedBlockId == null) return;
        final editorState = ref.read(entryEditorProvider);
        final index = editorState.blocks.indexWhere((b) => b.id == _focusedBlockId);
        if (index == -1) return;
        final targetBlock = editorState.blocks[index];
        if (targetBlock is! TextBlock) return;

        final currentText = targetBlock.text;
        final start = _selectionStart == -1 ? currentText.length : _selectionStart;
        final end = _selectionEnd == -1 ? currentText.length : _selectionEnd;
        const bulletText = '\n• ';
        final newText = currentText.replaceRange(start, end, bulletText);

        ref.read(entryEditorProvider.notifier).updateTextBlock(targetBlock.id, newText);
        break;

      case ToolbarAction.tags:
        final entryId = await _ensureSavedAndGetId();
        if (entryId == null || !mounted) return;
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0C1327),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: _TagManagerSheet(entryId: entryId),
            ),
          ),
        );
        break;

      case ToolbarAction.voice:
        final entryId = await _ensureSavedAndGetId();
        if (entryId == null || !mounted) return;
        final voiceData = await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (ctx) => const VoiceRecorderSheet(),
        );
        if (voiceData != null) {
          final filePath = voiceData['path'] as String;
          final duration = voiceData['duration'] as int? ?? 10;
          final attachmentRepository = ref.read(attachmentRepositoryProvider);
          final attachment = await attachmentRepository.addAttachment(
            entryId: entryId,
            sourcePath: filePath,
          );
          final voiceBlock = VoiceBlock(
            id: 'voice_${DateTime.now().millisecondsSinceEpoch}',
            fileName: attachment.fileName,
            duration: duration,
          );
          _insertBlockAtCursor(voiceBlock);
        }
        break;

      case ToolbarAction.draw:
        final entryId = await _ensureSavedAndGetId();
        if (entryId == null || !mounted) return;
        final drawingPath = await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const DrawingCanvasScreen()),
        );
        if (drawingPath != null) {
          final attachmentRepository = ref.read(attachmentRepositoryProvider);
          final attachment = await attachmentRepository.addAttachment(
            entryId: entryId,
            sourcePath: drawingPath,
          );
          final drawingBlock = DrawingBlock(
            id: 'drawing_${DateTime.now().millisecondsSinceEpoch}',
            fileName: attachment.fileName,
          );
          _insertBlockAtCursor(drawingBlock);
        }
        break;
    }
  }

  Widget _sheetOptionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Nunito',
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  SnackBar _snackBar(String msg, {bool isError = false}) => SnackBar(
        content: Text(
          msg,
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF6C63FF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      );

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(entryEditorProvider);
    final customTheme = ref.watch(customThemeProvider);
    final settings = ref.watch(settingsProvider);
    final activeBgColor = _editorBgColor ?? customTheme.editorBg;
    final isDark = customTheme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: activeBgColor,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // Top Custom Navigation bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new_rounded, color: customTheme.editorText),
                        onPressed: () => context.pop(),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.more_horiz_rounded, color: customTheme.editorText),
                            onPressed: () {
                              if (!_isNew) {
                                // show delete confirmation
                                showDialog<void>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: customTheme.cardBg,
                                    title: Text(
                                      'Delete Entry',
                                      style: TextStyle(
                                        color: customTheme.textPrimary,
                                        fontFamily: 'Nunito',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    content: Text(
                                      'Delete this diary entry permanently?',
                                      style: TextStyle(
                                        color: customTheme.textSecondary,
                                        fontFamily: 'Nunito',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        child: Text('Cancel', style: TextStyle(color: customTheme.textSecondary)),
                                        onPressed: () => Navigator.pop(ctx),
                                      ),
                                      TextButton(
                                        child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                        onPressed: () async {
                                          Navigator.pop(ctx);
                                          final navigator = Navigator.of(context);
                                          final success = await ref.read(entryEditorProvider.notifier).delete();
                                          if (success && mounted) {
                                            navigator.pop('deleted');
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: customTheme.primary,
                              foregroundColor: isDark ? Colors.black : Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Text(
                              'Save',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Date & Mood Row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Date Selector format: 14 Jun, 2026 ▼
                      EditorDateWidget(
                        date: editorState.selectedDate ?? DateTime.now(),
                        onDateChanged: (newDate) {
                          ref.read(entryEditorProvider.notifier).setDate(newDate);
                        },
                        theme: customTheme,
                      ),

                      // Mood circle button
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _showMoodPopup = !_showMoodPopup;
                          });
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: customTheme.cardBg,
                            border: Border.all(color: customTheme.cardBorder),
                          ),
                          child: Center(
                            child: Text(
                              editorState.selectedMood?.emojiForStyle(settings.moodStyle) ??
                                  (settings.moodStyle == 'kawaii'
                                      ? '🌸'
                                      : settings.moodStyle == 'neon'
                                          ? '🛸'
                                          : '😐'),
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable Reorderable Blocks list
                Expanded(
                  child: ReorderableListView(
                    header: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                      child: TextField(
                        controller: _titleController,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: customTheme.editorText,
                          height: 1.3,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Title',
                          hintStyle: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: customTheme.editorHint,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    buildDefaultDragHandles: false,
                    onReorder: (oldIndex, newIndex) {
                      ref.read(entryEditorProvider.notifier).reorderBlocks(oldIndex, newIndex);
                    },
                    children: [
                      for (int index = 0; index < editorState.blocks.length; index++) ...[
                        BlockWidget(
                          key: ValueKey(editorState.blocks[index].id),
                          block: editorState.blocks[index],
                          index: index,
                          isEditable: true,
                          focusNode: _getFocusNode(editorState.blocks[index].id),
                          onSelectionChanged: (selection) {
                            _focusedBlockId = editorState.blocks[index].id;
                            _focusedCursorOffset = selection.baseOffset;
                            _selectionStart = selection.start;
                            _selectionEnd = selection.end;
                          },
                          onFocused: () {
                            _focusedBlockId = editorState.blocks[index].id;
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                // Bottom Editor Toolbar (No floating, sits right above keyboard if open)
                EditorToolbar(
                  onAction: _handleToolbarAction,
                  hasRedDot: _bgColorIndex > 0,
                ),
              ],
            ),
          ),

          // Mood Popup overlay
          if (_showMoodPopup)
            MoodPopup(
              selectedMood: editorState.selectedMood,
              onMoodSelected: (mood) {
                ref.read(entryEditorProvider.notifier).setMood(mood);
                setState(() {
                  _showMoodPopup = false;
                });
              },
              onDismiss: () {
                setState(() {
                  _showMoodPopup = false;
                });
              },
            ),
        ],
      ),
    );
  }
}

// Custom internal Tag Manager sheet for Editor toolbar
class _TagManagerSheet extends ConsumerStatefulWidget {
  const _TagManagerSheet({required this.entryId});
  final int entryId;

  @override
  ConsumerState<_TagManagerSheet> createState() => _TagManagerSheetState();
}

class _TagManagerSheetState extends ConsumerState<_TagManagerSheet> {
  final _nameCtrl = TextEditingController();
  String _selectedColor = '#6366F1';

  static const List<String> _palette = [
    '#EF4444', '#F97316', '#EAB308', '#22C55E',
    '#06B6D4', '#3B82F6', '#6366F1', '#A855F7',
    '#EC4899', '#64748B',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allTagsAsync = ref.watch(allTagsProvider);
    final entryTagsAsync = ref.watch(tagsForEntryProvider(widget.entryId));

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tags',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  style: const TextStyle(color: Colors.white, fontFamily: 'Nunito'),
                  decoration: InputDecoration(
                    hintText: 'New tag name...',
                    hintStyle: const TextStyle(color: Colors.white30, fontFamily: 'Nunito'),
                    fillColor: Colors.white.withAlpha(10),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () async {
                  final name = _nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final tag = await ref.read(tagManagerProvider.notifier).createTag(
                        name: name,
                        colorHex: _selectedColor,
                      );
                  if (tag != null) {
                    await ref.read(tagManagerProvider.notifier).assignTag(widget.entryId, tag.id);
                    _nameCtrl.clear();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _palette.length,
              itemBuilder: (ctx, i) {
                final hex = _palette[i];
                final color = Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));
                final isSelected = _selectedColor == hex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = hex),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'All Tags',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: allTagsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const SizedBox.shrink(),
              data: (allTags) => entryTagsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (entryTags) {
                  final assignedIds = entryTags.map((t) => t.id).toSet();
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allTags.map((tag) {
                      final isAssigned = assignedIds.contains(tag.id);
                      return FilterChip(
                        label: Text(tag.name),
                        selected: isAssigned,
                        selectedColor: tag.color.withAlpha(60),
                        checkmarkColor: tag.color,
                        labelStyle: TextStyle(
                          color: isAssigned ? tag.color : Colors.white70,
                          fontFamily: 'Nunito',
                        ),
                        backgroundColor: Colors.white.withAlpha(10),
                        onSelected: (selected) {
                          ref.read(tagManagerProvider.notifier).toggleTag(
                                entryId: widget.entryId,
                                tagId: tag.id,
                                currentlyAssigned: isAssigned,
                              );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
