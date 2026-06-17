import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/domain/entities/attachment_entity.dart';
import 'package:my_listener/presentation/providers/attachment_provider.dart';

/// Full-screen photo viewer with swipe-between-photos support.
/// Supports long-press delete when [allowDelete] is true.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.attachments,
    required this.initialIndex,
    this.allowDelete = false,
  });

  final List<AttachmentEntity> attachments;
  final int initialIndex;
  final bool allowDelete;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  late List<AttachmentEntity> _attachments;
  bool _barsVisible = true;

  @override
  void initState() {
    super.initState();
    _attachments = List.from(widget.attachments);
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleBars() => setState(() => _barsVisible = !_barsVisible);

  Future<void> _confirmDelete(BuildContext context) async {
    final attachment = _attachments[_currentIndex];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Photo',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Remove this photo from the entry? This cannot be undone.',
          style: TextStyle(fontFamily: 'Nunito'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Delete',
              style: TextStyle(fontFamily: 'Nunito', color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(attachmentManagerProvider.notifier).deleteAttachment(attachment);
    HapticFeedback.mediumImpact();

    setState(() {
      _attachments.removeAt(_currentIndex);
      if (_attachments.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      _currentIndex = _currentIndex.clamp(0, _attachments.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_attachments.isEmpty) return const SizedBox.shrink();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.black,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Photo PageView ───────────────────────────────────────────
            GestureDetector(
              onTap: _toggleBars,
              child: PageView.builder(
                controller: _pageController,
                itemCount: _attachments.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (context, index) {
                  final attachment = _attachments[index];
                  return _PhotoPage(attachment: attachment);
                },
              ),
            ),

            // ── Top bar ──────────────────────────────────────────────────
            AnimatedOpacity(
              opacity: _barsVisible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: SafeArea(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withAlpha(160),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const Spacer(),
                      // Counter
                      Text(
                        '${_currentIndex + 1} / ${_attachments.length}',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      // Delete button
                      if (widget.allowDelete)
                        IconButton(
                          onPressed: () => _confirmDelete(context),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          tooltip: 'Delete photo',
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom indicator dots ────────────────────────────────────
            if (_attachments.length > 1)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  opacity: _barsVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withAlpha(140),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _attachments.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _currentIndex ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: i == _currentIndex
                                ? Colors.white
                                : Colors.white.withAlpha(100),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Individual Photo Page ────────────────────────────────────────────────────

class _PhotoPage extends ConsumerWidget {
  const _PhotoPage({required this.attachment});

  final AttachmentEntity attachment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pathAsync = ref.watch(attachmentPathProvider(attachment));

    return pathAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 2,
        ),
      ),
      error: (_, __) => const Center(
        child: Icon(Icons.broken_image_rounded, color: Colors.white54, size: 60),
      ),
      data: (path) {
        final file = File(path);
        if (!file.existsSync()) {
          return const Center(
            child: Icon(Icons.image_not_supported_rounded,
                color: Colors.white54, size: 60),
          );
        }
        return Hero(
          tag: 'photo_${attachment.id}',
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4,
            child: Center(
              child: Image.file(file, fit: BoxFit.contain),
            ),
          ),
        );
      },
    );
  }
}
