import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/presentation/providers/settings_provider.dart';

/// Mood popup shown when user taps the mood emoji button in the top-right.
/// Rendered as an overlay anchored below the mood button.
class MoodPopup extends ConsumerWidget {
  const MoodPopup({
    super.key,
    required this.selectedMood,
    required this.onMoodSelected,
    required this.onDismiss,
  });

  final Mood? selectedMood;
  final void Function(Mood) onMoodSelected;
  final VoidCallback onDismiss;

  static const List<Mood> _row1 = [
    Mood.neutral,
    Mood.happy,
    Mood.excited,
    Mood.loved,
    Mood.calm,
  ];
  static const List<Mood> _row2 = [
    Mood.sad,
    Mood.angry,
    Mood.anxious,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final moodStyle = settings.moodStyle;

    return GestureDetector(
      onTap: onDismiss,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          // Full-screen dismiss area
          const SizedBox.expand(),
          Positioned(
            top: 80,
            right: 12,
            child: GestureDetector(
              onTap: () {}, // absorb taps inside popup
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 280,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2D50),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(100),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'How are you feeling today?',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: onDismiss,
                            child: const Text(
                              'Close',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 13,
                                color: Colors.white60,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: _row1
                            .map((m) => _MoodCircle(
                                  mood: m,
                                  isSelected: selectedMood == m,
                                  moodStyle: moodStyle,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    onMoodSelected(m);
                                  },
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: _row2
                            .map((m) => _MoodCircle(
                                  mood: m,
                                  isSelected: selectedMood == m,
                                  moodStyle: moodStyle,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    onMoodSelected(m);
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodCircle extends StatelessWidget {
  const _MoodCircle({
    required this.mood,
    required this.isSelected,
    required this.moodStyle,
    required this.onTap,
  });

  final Mood mood;
  final bool isSelected;
  final String moodStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? mood.color.withAlpha(60) : Colors.transparent,
          border: Border.all(
            color: isSelected ? mood.color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            mood.emojiForStyle(moodStyle),
            style: TextStyle(fontSize: isSelected ? 26 : 24),
          ),
        ),
      ),
    );
  }
}
