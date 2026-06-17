import 'package:flutter/material.dart';

/// The eight moods available for journal entries.
enum Mood {
  neutral,
  happy,
  excited,
  loved,
  calm,
  sad,
  angry,
  anxious;

  /// Human-readable label
  String get label => switch (this) {
        Mood.happy => 'Happy',
        Mood.excited => 'Excited',
        Mood.loved => 'Loved',
        Mood.calm => 'Calm',
        Mood.neutral => 'Neutral',
        Mood.sad => 'Sad',
        Mood.angry => 'Angry',
        Mood.anxious => 'Anxious',
      };

  /// Emoji representation
  String get emoji => switch (this) {
        Mood.happy => '😊',
        Mood.excited => '🤩',
        Mood.loved => '🥰',
        Mood.calm => '😌',
        Mood.neutral => '😐',
        Mood.sad => '😢',
        Mood.angry => '😠',
        Mood.anxious => '😰',
      };

  /// Emoji representation for a custom style pack
  String emojiForStyle(String style) {
    switch (style) {
      case 'kawaii':
        return switch (this) {
          Mood.happy => '🥺',
          Mood.excited => '😸',
          Mood.loved => '💖',
          Mood.calm => '🧸',
          Mood.neutral => '🌸',
          Mood.sad => '😭',
          Mood.angry => '😡',
          Mood.anxious => '👻',
        };
      case 'neon':
        return switch (this) {
          Mood.happy => '😎',
          Mood.excited => '⚡',
          Mood.loved => '🔥',
          Mood.calm => '🌴',
          Mood.neutral => '🛸',
          Mood.sad => '🌧️',
          Mood.angry => '💀',
          Mood.anxious => '🌀',
        };
      case 'classic':
        return switch (this) {
          Mood.happy => '🙂',
          Mood.excited => '😀',
          Mood.loved => '😍',
          Mood.calm => '😌',
          Mood.neutral => '😐',
          Mood.sad => '🙁',
          Mood.angry => '👿',
          Mood.anxious => '😨',
        };
      default:
        return emoji;
    }
  }

  /// Brand color associated with this mood
  Color get color => switch (this) {
        Mood.happy => const Color(0xFFFFB340),
        Mood.excited => const Color(0xFFFF6B9D),
        Mood.loved => const Color(0xFFE91E8C),
        Mood.calm => const Color(0xFF4ECDC4),
        Mood.neutral => const Color(0xFF9B9EBD),
        Mood.sad => const Color(0xFF74A3E8),
        Mood.angry => const Color(0xFFFF6B6B),
        Mood.anxious => const Color(0xFF26A69A),
      };

  /// Background tint (low-opacity version of [color]) for chips / badges
  Color get tintColor => color.withAlpha(40);

  /// Parse from string stored in the database. Returns null if unknown.
  static Mood? fromString(String? value) {
    if (value == null) return null;
    return Mood.values.where((m) => m.name == value).firstOrNull;
  }

  /// Value stored in the database
  String get dbValue => name;
}
