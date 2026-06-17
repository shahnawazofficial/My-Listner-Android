import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:my_listener/core/theme/custom_theme.dart';

/// Editable date widget displayed in the top-left of the editor.
/// Shows day (large) and "Mon, yyyy" on click opens a date picker.
class EditorDateWidget extends StatelessWidget {
  const EditorDateWidget({
    super.key,
    required this.date,
    required this.onDateChanged,
    required this.theme,
  });

  final DateTime date;
  final void Function(DateTime) onDateChanged;
  final CustomTheme theme;

  Future<void> _pickDate(BuildContext context) async {
    HapticFeedback.lightImpact();
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: theme.primary,
                surface: theme.cardBg,
                onSurface: theme.textPrimary,
              ),
          dialogTheme: DialogThemeData(
            backgroundColor: theme.cardBg,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) onDateChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('dd').format(date);
    final rest = DateFormat('MMM, yyyy').format(date);

    return GestureDetector(
      onTap: () => _pickDate(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Day number with a thick primary underline decoration
          Container(
            padding: const EdgeInsets.only(bottom: 2),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.primary,
                  width: 3.0,
                ),
              ),
            ),
            child: Text(
              day,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: theme.editorText,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                rest,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.editorText.withAlpha(200),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_drop_down,
                color: theme.editorText.withAlpha(150),
                size: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
