import 'package:my_listener/domain/entities/mood.dart';
import 'package:my_listener/domain/entities/entry_block.dart';

/// Pure domain model for a diary entry – no database dependencies
class EntryEntity {
  const EntryEntity({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.mood,
  });

  final int id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Optional mood — null means not set
  final Mood? mood;

  /// Returns parsed blocks of the entry
  List<EntryBlock> get blocks => EntryBlock.fromJsonList(content);

  /// Helper to get plain text content from blocks
  String get plainText {
    return blocks
        .whereType<TextBlock>()
        .map((b) => b.text.trim())
        .where((t) => t.isNotEmpty)
        .join(' ');
  }

  /// Returns the display title — falls back to first content line if title is blank
  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    for (final block in blocks) {
      if (block is TextBlock && block.text.trim().isNotEmpty) {
        final firstLine = block.text.trim().split('\n').first.trim();
        if (firstLine.isNotEmpty) return firstLine;
      }
    }
    return 'Untitled entry';
  }

  /// Returns a short preview of the content (max 120 chars)
  String get preview {
    final trimmed = plainText.trim();
    if (trimmed.isEmpty) return 'No content yet…';
    return trimmed.length > 120 ? '${trimmed.substring(0, 120)}…' : trimmed;
  }

  /// Word count of the content
  int get wordCount {
    final words = plainText.trim().split(RegExp(r'\s+'));
    return words.where((w) => w.isNotEmpty).length;
  }

  EntryEntity copyWith({
    int? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    Mood? mood,
    bool clearMood = false,
  }) {
    return EntryEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      mood: clearMood ? null : mood ?? this.mood,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EntryEntity && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
