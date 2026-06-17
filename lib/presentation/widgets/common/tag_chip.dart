import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';

/// A small, colored pill chip representing a [TagEntity].
/// [onDelete] shows a close button when provided.
/// [isSelected] highlights the chip with full opacity.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.tag,
    this.onTap,
    this.onDelete,
    this.isSelected = false,
    this.compact = false,
  });

  final TagEntity tag;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final bool isSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = tag.color;

    return GestureDetector(
      onTap: () {
        if (onTap != null) HapticFeedback.selectionClick();
        onTap?.call();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withAlpha(isDark ? 80 : 55)
              : color.withAlpha(isDark ? 38 : 25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : color.withAlpha(isDark ? 100 : 80),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Color dot
            Container(
              width: compact ? 6 : 7,
              height: compact ? 6 : 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            SizedBox(width: compact ? 4 : 5),
            // Tag name
            Text(
              tag.name,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: compact ? 11 : 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
            // Delete button
            if (onDelete != null) ...[
              const SizedBox(width: 3),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDelete!();
                },
                child: Icon(
                  Icons.close_rounded,
                  size: compact ? 12 : 14,
                  color: color.withAlpha(200),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
