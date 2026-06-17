import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/domain/entities/attachment_entity.dart';
import 'package:my_listener/presentation/providers/attachment_provider.dart';
import 'package:my_listener/presentation/screens/entry/photo_viewer_screen.dart';

/// Displays a grid of photo thumbnails for a given entry.
/// [onAddPhoto] is an optional callback for adding new photos (shown as + tile).
/// [onDelete] is shown when [allowDelete] is true.
class PhotoGrid extends ConsumerWidget {
  const PhotoGrid({
    super.key,
    required this.entryId,
    this.onAddPhoto,
    this.allowDelete = false,
  });

  final int entryId;
  final VoidCallback? onAddPhoto;
  final bool allowDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachmentsAsync = ref.watch(attachmentsForEntryProvider(entryId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return attachmentsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (attachments) {
        if (attachments.isEmpty && onAddPhoto == null) {
          return const SizedBox.shrink();
        }

        final itemCount = attachments.length + (onAddPhoto != null ? 1 : 0);
        if (itemCount == 0) return const SizedBox.shrink();

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            // Last tile = "Add Photo" button (only when onAddPhoto is set)
            if (onAddPhoto != null && index == itemCount - 1) {
              return _AddPhotoTile(onTap: onAddPhoto!, isDark: isDark)
                  .animate()
                  .fadeIn(delay: Duration(milliseconds: 60 * index), duration: 250.ms);
            }

            final attachment = attachments[index];
            return _PhotoThumbnail(
              attachment: attachment,
              allAttachments: attachments,
              initialIndex: index,
              isDark: isDark,
              allowDelete: allowDelete,
            )
                .animate()
                .fadeIn(delay: Duration(milliseconds: 60 * index), duration: 250.ms)
                .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1),
                    delay: Duration(milliseconds: 60 * index), duration: 250.ms);
          },
        );
      },
    );
  }
}

// ─── Individual Photo Thumbnail ───────────────────────────────────────────────

class _PhotoThumbnail extends ConsumerWidget {
  const _PhotoThumbnail({
    required this.attachment,
    required this.allAttachments,
    required this.initialIndex,
    required this.isDark,
    required this.allowDelete,
  });

  final AttachmentEntity attachment;
  final List<AttachmentEntity> allAttachments;
  final int initialIndex;
  final bool isDark;
  final bool allowDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pathAsync = ref.watch(attachmentPathProvider(attachment));

    return pathAsync.when(
      loading: () => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.dividerLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
      error: (_, __) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.dividerLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.broken_image_rounded, color: AppColors.error),
      ),
      data: (path) {
        final file = File(path);
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => PhotoViewerScreen(
                  attachments: allAttachments,
                  initialIndex: initialIndex,
                  allowDelete: allowDelete,
                ),
                transitionsBuilder: (_, animation, __, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
              ),
            );
          },
          child: Hero(
            tag: 'photo_${attachment.id}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: file.existsSync()
                  ? Image.file(
                      file,
                      fit: BoxFit.cover,
                      cacheWidth: 300,
                    )
                  : Container(
                      color: isDark ? AppColors.cardDark : AppColors.dividerLight,
                      child: const Icon(Icons.image_not_supported_rounded,
                          color: AppColors.primary),
                    ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Add Photo Button Tile ────────────────────────────────────────────────────

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap, required this.isDark});

  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.primary.withAlpha(isDark ? 80 : 60),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_rounded,
              size: 28,
              color: AppColors.primary.withAlpha(isDark ? 200 : 180),
            ),
            const SizedBox(height: 4),
            Text(
              'Add',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary.withAlpha(isDark ? 200 : 180),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Horizontal strip for editor ─────────────────────────────────────────────

/// Compact horizontal scrollable photo strip shown in the entry editor.
/// Always shows an "Add Photo" button as the first item.
class PhotoStrip extends ConsumerWidget {
  const PhotoStrip({
    super.key,
    required this.entryId,
    required this.onAddPhoto,
    required this.isDark,
  });

  final int entryId;
  final VoidCallback onAddPhoto;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachmentsAsync = ref.watch(attachmentsForEntryProvider(entryId));

    return attachmentsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (attachments) => SizedBox(
        height: 84,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          children: [
            // Add button always first
            _StripAddButton(onTap: onAddPhoto, isDark: isDark),
            const SizedBox(width: 8),
            ...attachments.asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _StripThumbnail(
                      attachment: e.value,
                      allAttachments: attachments,
                      index: e.key,
                      isDark: isDark,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _StripAddButton extends StatelessWidget {
  const _StripAddButton({required this.onTap, required this.isDark});
  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primary.withAlpha(isDark ? 80 : 60),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_rounded,
                size: 26, color: AppColors.primary.withAlpha(isDark ? 200 : 180)),
            const SizedBox(height: 2),
            Text(
              'Photo',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primary.withAlpha(isDark ? 200 : 180),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StripThumbnail extends ConsumerWidget {
  const _StripThumbnail({
    required this.attachment,
    required this.allAttachments,
    required this.index,
    required this.isDark,
  });

  final AttachmentEntity attachment;
  final List<AttachmentEntity> allAttachments;
  final int index;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pathAsync = ref.watch(attachmentPathProvider(attachment));

    return pathAsync.when(
      loading: () => Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.dividerLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
          ),
        ),
      ),
      error: (_, __) => const SizedBox(width: 72, height: 72),
      data: (path) {
        final file = File(path);
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => PhotoViewerScreen(
                  attachments: allAttachments,
                  initialIndex: index,
                  allowDelete: true,
                ),
                transitionsBuilder: (_, animation, __, child) =>
                    FadeTransition(opacity: animation, child: child),
              ),
            );
          },
          child: Hero(
            tag: 'photo_${attachment.id}',
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isDark ? AppColors.cardDark : AppColors.dividerLight,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: file.existsSync()
                    ? Image.file(file, fit: BoxFit.cover, cacheWidth: 200)
                    : const Icon(Icons.broken_image_rounded, color: AppColors.error),
              ),
            ),
          ).animate().fadeIn(duration: 200.ms).scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 200.ms,
                curve: Curves.easeOut,
              ),
        );
      },
    );
  }
}
