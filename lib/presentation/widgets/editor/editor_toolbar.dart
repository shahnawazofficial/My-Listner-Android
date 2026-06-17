import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The 9 actions the toolbar can fire.
enum ToolbarAction {
  background,
  photo,
  sticker,
  mood,
  textFormat,
  bulletList,
  tags,
  voice,
  draw,
}

/// Floating bottom toolbar matching the reference screenshot.
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    super.key,
    required this.onAction,
    this.hasRedDot = false,
  });

  final void Function(ToolbarAction) onAction;
  final bool hasRedDot;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2744),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(80),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ToolBtn(
            icon: Icons.brush_rounded,
            action: ToolbarAction.background,
            onAction: onAction,
            hasDot: hasRedDot,
          ),
          _ToolBtn(
            icon: Icons.image_outlined,
            action: ToolbarAction.photo,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.star_border_rounded,
            action: ToolbarAction.sticker,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.sentiment_satisfied_alt_outlined,
            action: ToolbarAction.mood,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.text_fields_rounded,
            action: ToolbarAction.textFormat,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.format_list_bulleted_rounded,
            action: ToolbarAction.bulletList,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.label_outline_rounded,
            action: ToolbarAction.tags,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.mic_none_rounded,
            action: ToolbarAction.voice,
            onAction: onAction,
          ),
          _ToolBtn(
            icon: Icons.edit_outlined,
            action: ToolbarAction.draw,
            onAction: onAction,
          ),
        ],
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.action,
    required this.onAction,
    this.hasDot = false,
  });

  final IconData icon;
  final ToolbarAction action;
  final void Function(ToolbarAction) onAction;
  final bool hasDot;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onAction(action);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, color: Colors.white70, size: 22),
          ),
          if (hasDot)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
