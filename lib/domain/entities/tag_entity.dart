import 'package:flutter/material.dart';

/// Preset tag colors users can choose from
const List<String> kTagColorPalette = [
  '#EF4444', // red
  '#F97316', // orange
  '#EAB308', // yellow
  '#22C55E', // green
  '#06B6D4', // cyan
  '#3B82F6', // blue
  '#6366F1', // indigo (default)
  '#A855F7', // violet
  '#EC4899', // pink
  '#64748B', // slate
];

/// Pure domain model for a user-defined tag
class TagEntity {
  const TagEntity({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.createdAt,
  });

  final int id;
  final String name;

  /// Hex color string, e.g. '#6366F1'
  final String colorHex;
  final DateTime createdAt;

  /// Converts [colorHex] to a Flutter [Color]
  Color get color {
    final hex = colorHex.replaceFirst('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  /// Light tint of the tag color (for chip backgrounds)
  Color get tintColor => color.withAlpha(38);

  TagEntity copyWith({int? id, String? name, String? colorHex, DateTime? createdAt}) {
    return TagEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TagEntity && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TagEntity(id: $id, name: $name, color: $colorHex)';
}
