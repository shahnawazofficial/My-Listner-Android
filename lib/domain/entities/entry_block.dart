import 'dart:convert';

sealed class EntryBlock {
  const EntryBlock({required this.id});

  final String id;

  String get type;

  Map<String, dynamic> toJson();

  static List<EntryBlock> fromJsonList(String jsonStr) {
    if (jsonStr.isEmpty) {
      return [TextBlock(id: 'text_0', text: '')];
    }
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      final blocks = list.map((item) => fromJson(item as Map<String, dynamic>)).toList();
      if (blocks.isEmpty) {
        return [TextBlock(id: 'text_0', text: '')];
      }
      return blocks;
    } catch (_) {
      // If it fails to parse as JSON, treat the entire jsonStr as a TextBlock!
      return [TextBlock(id: 'text_0', text: jsonStr)];
    }
  }

  static String toJsonList(List<EntryBlock> blocks) {
    return jsonEncode(blocks.map((b) => b.toJson()).toList());
  }

  static EntryBlock fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    final id = json['id'] as String? ?? '';
    switch (type) {
      case 'text':
        return TextBlock(
          id: id,
          text: json['text'] as String? ?? '',
        );
      case 'image':
        return ImageBlock(
          id: id,
          fileName: json['fileName'] as String? ?? '',
          width: (json['width'] as num?)?.toDouble() ?? 300.0,
          height: (json['height'] as num?)?.toDouble() ?? 200.0,
        );
      case 'sticker':
        return StickerBlock(
          id: id,
          sticker: json['sticker'] as String? ?? '',
          size: (json['size'] as num?)?.toDouble() ?? 80.0,
          rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
        );
      case 'drawing':
        return DrawingBlock(
          id: id,
          fileName: json['fileName'] as String? ?? '',
          width: (json['width'] as num?)?.toDouble() ?? 300.0,
          height: (json['height'] as num?)?.toDouble() ?? 300.0,
        );
      case 'voice':
        return VoiceBlock(
          id: id,
          fileName: json['fileName'] as String? ?? '',
          duration: json['duration'] as int? ?? 0,
        );
      default:
        throw Exception('Unknown block type: $type');
    }
  }
}

class TextBlock extends EntryBlock {
  const TextBlock({
    required super.id,
    this.text = '',
  });

  final String text;

  @override
  String get type => 'text';

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'text': text,
      };

  TextBlock copyWith({String? text}) {
    return TextBlock(
      id: id,
      text: text ?? this.text,
    );
  }
}

class ImageBlock extends EntryBlock {
  const ImageBlock({
    required super.id,
    required this.fileName,
    this.width = 300.0,
    this.height = 200.0,
  });

  final String fileName;
  final double width;
  final double height;

  @override
  String get type => 'image';

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'fileName': fileName,
        'width': width,
        'height': height,
      };

  ImageBlock copyWith({String? fileName, double? width, double? height}) {
    return ImageBlock(
      id: id,
      fileName: fileName ?? this.fileName,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }
}

class StickerBlock extends EntryBlock {
  const StickerBlock({
    required super.id,
    required this.sticker,
    this.size = 80.0,
    this.rotation = 0.0,
  });

  final String sticker;
  final double size;
  final double rotation;

  @override
  String get type => 'sticker';

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'sticker': sticker,
        'size': size,
        'rotation': rotation,
      };

  StickerBlock copyWith({String? sticker, double? size, double? rotation}) {
    return StickerBlock(
      id: id,
      sticker: sticker ?? this.sticker,
      size: size ?? this.size,
      rotation: rotation ?? this.rotation,
    );
  }
}

class DrawingBlock extends EntryBlock {
  const DrawingBlock({
    required super.id,
    required this.fileName,
    this.width = 300.0,
    this.height = 300.0,
  });

  final String fileName;
  final double width;
  final double height;

  @override
  String get type => 'drawing';

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'fileName': fileName,
        'width': width,
        'height': height,
      };

  DrawingBlock copyWith({String? fileName, double? width, double? height}) {
    return DrawingBlock(
      id: id,
      fileName: fileName ?? this.fileName,
      width: width ?? this.width,
      height: height ?? this.height,
    );
  }
}

class VoiceBlock extends EntryBlock {
  const VoiceBlock({
    required super.id,
    required this.fileName,
    required this.duration,
  });

  final String fileName;
  final int duration;

  @override
  String get type => 'voice';

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'fileName': fileName,
        'duration': duration,
      };

  VoiceBlock copyWith({String? fileName, int? duration}) {
    return VoiceBlock(
      id: id,
      fileName: fileName ?? this.fileName,
      duration: duration ?? this.duration,
    );
  }
}
