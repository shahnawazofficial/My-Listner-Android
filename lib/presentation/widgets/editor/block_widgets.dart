import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/domain/entities/entry_block.dart';
import 'package:my_listener/presentation/providers/entry_provider.dart';
import 'package:my_listener/presentation/providers/attachment_provider.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/presentation/screens/entry/drawing_canvas_screen.dart';
import 'package:my_listener/data/repositories/attachment_repository_impl.dart';

class BlockWidget extends ConsumerStatefulWidget {
  const BlockWidget({
    super.key,
    required this.block,
    required this.index,
    required this.isEditable,
    this.focusNode,
    this.onFocusTextBlock,
    this.onSelectionChanged,
    this.onFocused,
  });

  final EntryBlock block;
  final int index;
  final bool isEditable;
  final FocusNode? focusNode;
  final VoidCallback? onFocusTextBlock;
  final ValueChanged<TextSelection>? onSelectionChanged;
  final VoidCallback? onFocused;

  @override
  ConsumerState<BlockWidget> createState() => _BlockWidgetState();
}

class _BlockWidgetState extends ConsumerState<BlockWidget> {
  bool _isSelected = false;
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    if (widget.block is TextBlock) {
      _textController = TextEditingController(text: (widget.block as TextBlock).text);
      _textController.addListener(_handleTextControllerListener);
    }
    widget.focusNode?.addListener(_handleFocusNodeListener);
  }

  void _handleTextControllerListener() {
    widget.onSelectionChanged?.call(_textController.selection);
  }

  void _handleFocusNodeListener() {
    if (widget.focusNode?.hasFocus == true) {
      widget.onFocused?.call();
    }
  }

  @override
  void didUpdateWidget(covariant BlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.block is TextBlock && oldWidget.block is TextBlock) {
      final oldText = (oldWidget.block as TextBlock).text;
      final newText = (widget.block as TextBlock).text;
      if (oldText != newText && _textController.text != newText) {
        _textController.text = newText;
      }
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_handleFocusNodeListener);
    if (widget.block is TextBlock) {
      _textController.removeListener(_handleTextControllerListener);
      _textController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final customTheme = ref.watch(customThemeProvider);

    Widget content;
    switch (block) {
      case TextBlock():
        content = _buildTextBlock(block, customTheme);
        break;
      case ImageBlock():
        content = _buildImageBlock(block, customTheme);
        break;
      case StickerBlock():
        content = _buildStickerBlock(block, customTheme);
        break;
      case DrawingBlock():
        content = _buildDrawingBlock(block, customTheme);
        break;
      case VoiceBlock():
        content = _buildVoiceBlock(block, customTheme);
        break;
    }

    if (!widget.isEditable) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: content,
      );
    }

    // Wrap with drag handle & interactive controls in editor
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _isSelected = !_isSelected;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6.0),
        decoration: BoxDecoration(
          border: Border.all(
            color: _isSelected ? customTheme.primary.withAlpha(150) : Colors.transparent,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: content,
            ),
            if (_isSelected && block is! TextBlock) ...[
              // Reorder / Drag handle (Left)
              Positioned(
                left: -6,
                top: 0,
                bottom: 0,
                child: Center(
                  child: ReorderableDragStartListener(
                    index: widget.index,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: customTheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.drag_indicator_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
              // Delete button (Top right)
              Positioned(
                right: -6,
                top: -6,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    ref.read(entryEditorProvider.notifier).deleteBlock(block.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  // ─── TEXT BLOCK ──────────────────────────────────────────────────────────
  Widget _buildTextBlock(TextBlock block, dynamic customTheme) {
    if (!widget.isEditable) {
      return SelectableText(
        block.text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: customTheme.textPrimary.withAlpha(220),
          height: 1.7,
        ),
      );
    }

    return TextField(
      controller: _textController,
      focusNode: widget.focusNode,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      style: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 16,
        color: customTheme.editorText.withAlpha(220),
        height: 1.7,
      ),
      decoration: InputDecoration(
        hintText: 'Write more here...',
        hintStyle: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 16,
          color: customTheme.editorHint,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        contentPadding: EdgeInsets.zero,
      ),
      onChanged: (val) {
        ref.read(entryEditorProvider.notifier).updateTextBlock(block.id, val);
      },
      onTap: widget.onFocusTextBlock,
    );
  }

  // ─── IMAGE BLOCK ─────────────────────────────────────────────────────────
  Widget _buildImageBlock(ImageBlock block, dynamic customTheme) {
    final pathAsync = ref.watch(filePathResolverProvider(block.fileName));

    Widget imageWidget = pathAsync.when(
      loading: () => Container(
        width: block.width,
        height: block.height,
        color: Colors.white12,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, __) => Container(
        width: block.width,
        height: block.height,
        color: Colors.red.withAlpha(30),
        child: const Center(child: Icon(Icons.error_outline_rounded, color: Colors.redAccent)),
      ),
      data: (path) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: block.width,
          height: block.height,
          fit: BoxFit.cover,
        ),
      ),
    );

    if (!widget.isEditable) {
      return GestureDetector(
        onTap: () => _previewImage(block.fileName),
        child: Align(
          alignment: Alignment.center,
          child: imageWidget,
        ),
      );
    }

    return Align(
      alignment: Alignment.center,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: () => _previewImage(block.fileName),
            child: imageWidget,
          ),
          if (_isSelected) ...[
            // Resize handle (Bottom-right)
            Positioned(
              right: -4,
              bottom: -4,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final newWidth = math.max(100.0, block.width + details.delta.dx);
                  final newHeight = math.max(100.0, block.height + details.delta.dy);
                  ref.read(entryEditorProvider.notifier).updateBlock(
                        block.id,
                        block.copyWith(width: newWidth, height: newHeight),
                      );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: customTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ),
          ]
        ],
      ),
    );
  }

  // ─── STICKER BLOCK ───────────────────────────────────────────────────────
  Widget _buildStickerBlock(StickerBlock block, dynamic customTheme) {
    Widget stickerWidget = Transform.rotate(
      angle: block.rotation,
      child: Text(
        block.sticker,
        style: TextStyle(fontSize: block.size),
      ),
    );

    if (!widget.isEditable) {
      return Align(
        alignment: Alignment.center,
        child: stickerWidget,
      );
    }

    return Align(
      alignment: Alignment.center,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          stickerWidget,
          if (_isSelected) ...[
            // Resize handle (Bottom-right)
            Positioned(
              right: -10,
              bottom: -10,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final newSize = math.max(32.0, block.size + details.delta.dx);
                  ref.read(entryEditorProvider.notifier).updateBlock(
                        block.id,
                        block.copyWith(size: newSize),
                      );
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: customTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.aspect_ratio_rounded, color: Colors.white, size: 12),
                ),
              ),
            ),
            // Rotate handle (Top-right)
            Positioned(
              right: -10,
              top: -10,
              child: GestureDetector(
                onPanUpdate: (details) {
                  // Calculate simple rotation change based on swipe horizontal movement
                  final newRotation = block.rotation + (details.delta.dx * 0.02);
                  ref.read(entryEditorProvider.notifier).updateBlock(
                        block.id,
                        block.copyWith(rotation: newRotation),
                      );
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: Colors.teal,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.rotate_right_rounded, color: Colors.white, size: 12),
                ),
              ),
            ),
          ]
        ],
      ),
    );
  }

  // ─── DRAWING BLOCK ───────────────────────────────────────────────────────
  Widget _buildDrawingBlock(DrawingBlock block, dynamic customTheme) {
    final pathAsync = ref.watch(filePathResolverProvider(block.fileName));

    Widget drawingWidget = pathAsync.when(
      loading: () => Container(
        width: block.width,
        height: block.height,
        color: Colors.white12,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, __) => Container(
        width: block.width,
        height: block.height,
        color: Colors.red.withAlpha(30),
        child: const Center(child: Icon(Icons.error_outline_rounded, color: Colors.redAccent)),
      ),
      data: (path) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: block.width,
          height: block.height,
          fit: BoxFit.contain,
        ),
      ),
    );

    if (!widget.isEditable) {
      return Align(
        alignment: Alignment.center,
        child: drawingWidget,
      );
    }

    return Align(
      alignment: Alignment.center,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          drawingWidget,
          if (_isSelected) ...[
            // Resize handle (Bottom-right)
            Positioned(
              right: -4,
              bottom: -4,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final newWidth = math.max(100.0, block.width + details.delta.dx);
                  final newHeight = math.max(100.0, block.height + details.delta.dy);
                  ref.read(entryEditorProvider.notifier).updateBlock(
                        block.id,
                        block.copyWith(width: newWidth, height: newHeight),
                      );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: customTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ),
            // Edit Sketchpad button (Top-left)
            Positioned(
              left: -4,
              top: -4,
              child: GestureDetector(
                onTap: () => _editDrawing(block),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF6C63FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ),
          ]
        ],
      ),
    );
  }

  // ─── VOICE BLOCK ─────────────────────────────────────────────────────────
  Widget _buildVoiceBlock(VoiceBlock block, dynamic customTheme) {
    return _VoiceNotePlayerCard(
      fileName: block.fileName,
      duration: block.duration,
      onDelete: widget.isEditable
          ? () {
              HapticFeedback.mediumImpact();
              ref.read(entryEditorProvider.notifier).deleteBlock(block.id);
            }
          : null,
    );
  }

  // Helpers
  void _previewImage(String fileName) async {
    final path = await ref.read(attachmentRepositoryProvider).resolveFilePath(fileName);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(File(path)),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editDrawing(DrawingBlock block) async {
    // Open sketchpad to draw again and overwrite/replace this block's image
    final drawingPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const DrawingCanvasScreen()),
    );
    if (drawingPath != null && mounted) {
      final attachmentRepository = ref.read(attachmentRepositoryProvider);
      // Delete existing drawing first
      try {
        final oldPath = await attachmentRepository.resolveFilePath(block.fileName);
        final oldFile = File(oldPath);
        if (oldFile.existsSync()) await oldFile.delete();
      } catch (_) {}

      // Add new drawing file
      // Generate safe unique filename
      final ext = '.png';
      final fileName = '${math.Random().nextInt(1000000)}_sketch$ext';
      final destPath = await attachmentRepository.resolveFilePath(fileName);
      await File(drawingPath).copy(destPath);

      ref.read(entryEditorProvider.notifier).updateBlock(
            block.id,
            block.copyWith(fileName: fileName),
          );
    }
  }
}

// Compact voice note player simulated card
class _VoiceNotePlayerCard extends StatefulWidget {
  const _VoiceNotePlayerCard({
    required this.fileName,
    required this.duration,
    this.onDelete,
  });

  final String fileName;
  final int duration;
  final VoidCallback? onDelete;

  @override
  State<_VoiceNotePlayerCard> createState() => _VoiceNotePlayerCardState();
}

class _VoiceNotePlayerCardState extends State<_VoiceNotePlayerCard> {
  bool _isPlaying = false;
  double _playbackPercent = 0.0;
  math.Random _random = math.Random();
  int _secondsPlayed = 0;

  void _togglePlay() {
    HapticFeedback.lightImpact();
    setState(() {
      _isPlaying = !_isPlaying;
    });

    if (_isPlaying) {
      // Simulate simple playback progress
      Future.doWhile(() async {
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted || !_isPlaying) return false;
        setState(() {
          _secondsPlayed += 1;
          _playbackPercent = widget.duration > 0 ? _secondsPlayed / widget.duration : 1.0;
          if (_secondsPlayed >= widget.duration) {
            _isPlaying = false;
            _secondsPlayed = 0;
            _playbackPercent = 0.0;
          }
        });
        return _isPlaying;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displaySecs = widget.duration > 0 ? widget.duration : 12;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2D50),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFF6C63FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Voice Note Recording',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                // Simple waveform or progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _playbackPercent > 0.0 ? _playbackPercent : null,
                    color: const Color(0xFF6C63FF),
                    backgroundColor: Colors.white12,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isPlaying ? '0:${_secondsPlayed.toString().padLeft(2, '0')}' : '0:$displaySecs seconds',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (widget.onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white54, size: 20),
              onPressed: widget.onDelete,
            ),
        ],
      ),
    );
  }
}
