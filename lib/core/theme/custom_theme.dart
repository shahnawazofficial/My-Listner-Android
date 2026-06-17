import 'package:flutter/material.dart';

enum ThemeArtworkType {
  midnightMountain,
  pinkDream,
  purpleNight,
  oceanBlue,
  sunset,
}

class CustomTheme {
  final String id;
  final String name;
  final Brightness brightness;
  final Color primary;
  final List<Color> bgGradient;
  final Color cardBg;
  final Color cardBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color navBg;
  final Color navBorder;
  final Color navActive;
  final Color navInactive;
  final Color editorBg;
  final Color editorText;
  final Color editorHint;
  final ThemeArtworkType artworkType;

  const CustomTheme({
    required this.id,
    required this.name,
    required this.brightness,
    required this.primary,
    required this.bgGradient,
    required this.cardBg,
    required this.cardBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.navBg,
    required this.navBorder,
    required this.navActive,
    required this.navInactive,
    required this.editorBg,
    required this.editorText,
    required this.editorHint,
    required this.artworkType,
  });

  static const List<CustomTheme> themes = [
    CustomTheme(
      id: 'midnight_mountain',
      name: 'Midnight Mountain',
      brightness: Brightness.dark,
      primary: Color(0xFF4DBEFF),
      bgGradient: [
        Color(0xFF0A0E1A),
        Color(0xFF101828),
        Color(0xFF162035),
        Color(0xFF0C1520),
      ],
      cardBg: Color(0xFF1A2540),
      cardBorder: Color(0xFF253050),
      textPrimary: Color(0xFFEEF4FF),
      textSecondary: Color(0xFF8BAED4),
      textHint: Color(0xFF4A6A8A),
      navBg: Color(0xFF111827),
      navBorder: Color(0xFF1D2D45),
      navActive: Color(0xFF4DBEFF),
      navInactive: Color(0xFF4A6A8A),
      editorBg: Color(0xFF0F1A30),
      editorText: Colors.white,
      editorHint: Colors.white30,
      artworkType: ThemeArtworkType.midnightMountain,
    ),
    CustomTheme(
      id: 'pink_dream',
      name: 'Pink Dream',
      brightness: Brightness.light,
      primary: Color(0xFFEC4899),
      bgGradient: [
        Color(0xFFFFF0F5),
        Color(0xFFFFD1DC),
        Color(0xFFFFB7C5),
        Color(0xFFFFA1B2),
      ],
      cardBg: Color(0xFFFFF7F9),
      cardBorder: Color(0xFFFBCFE8),
      textPrimary: Color(0xFF831843),
      textSecondary: Color(0xFFBE185D),
      textHint: Color(0xFFF472B6),
      navBg: Color(0xFFFFF0F5),
      navBorder: Color(0xFFFBCFE8),
      navActive: Color(0xFFEC4899),
      navInactive: Color(0xFFF472B6),
      editorBg: Color(0xFFFFF7F9),
      editorText: Color(0xFF831843),
      editorHint: Color(0xFFF472B6),
      artworkType: ThemeArtworkType.pinkDream,
    ),
    CustomTheme(
      id: 'purple_night',
      name: 'Purple Night',
      brightness: Brightness.dark,
      primary: Color(0xFFA855F7),
      bgGradient: [
        Color(0xFF1E1B4B),
        Color(0xFF311042),
        Color(0xFF4C1D95),
        Color(0xFF2E1065),
      ],
      cardBg: Color(0xFF2E1A47),
      cardBorder: Color(0xFF4C1D95),
      textPrimary: Color(0xFFF5F3FF),
      textSecondary: Color(0xFFC084FC),
      textHint: Color(0xFF7E22CE),
      navBg: Color(0xFF1E1B4B),
      navBorder: Color(0xFF4C1D95),
      navActive: Color(0xFFA855F7),
      navInactive: Color(0xFF7E22CE),
      editorBg: Color(0xFF2E1A47),
      editorText: Color(0xFFF5F3FF),
      editorHint: Color(0xFF7E22CE),
      artworkType: ThemeArtworkType.purpleNight,
    ),
    CustomTheme(
      id: 'ocean_blue',
      name: 'Ocean Blue',
      brightness: Brightness.light,
      primary: Color(0xFF0EA5E9),
      bgGradient: [
        Color(0xFFECFDF5),
        Color(0xFFE0F2FE),
        Color(0xFFBAE6FD),
        Color(0xFF7DD3FC),
      ],
      cardBg: Color(0xFFF0F9FF),
      cardBorder: Color(0xFFBAE6FD),
      textPrimary: Color(0xFF0369A1),
      textSecondary: Color(0xFF0284C7),
      textHint: Color(0xFF38BDF8),
      navBg: Color(0xFFECFDF5),
      navBorder: Color(0xFFBAE6FD),
      navActive: Color(0xFF0EA5E9),
      navInactive: Color(0xFF38BDF8),
      editorBg: Color(0xFFF0F9FF),
      editorText: Color(0xFF0369A1),
      editorHint: Color(0xFF38BDF8),
      artworkType: ThemeArtworkType.oceanBlue,
    ),
    CustomTheme(
      id: 'sunset',
      name: 'Sunset',
      brightness: Brightness.dark,
      primary: Color(0xFFF97316),
      bgGradient: [
        Color(0xFF450A0A),
        Color(0xFF781A1A),
        Color(0xFF991B1B),
        Color(0xFFC2410C),
      ],
      cardBg: Color(0xFF5A1A1A),
      cardBorder: Color(0xFF991B1B),
      textPrimary: Color(0xFFFEF2F2),
      textSecondary: Color(0xFFFDBA74),
      textHint: Color(0xFFEA580C),
      navBg: Color(0xFF450A0A),
      navBorder: Color(0xFF991B1B),
      navActive: Color(0xFFF97316),
      navInactive: Color(0xFFEA580C),
      editorBg: Color(0xFF5A1A1A),
      editorText: Color(0xFFFEF2F2),
      editorHint: Color(0xFFEA580C),
      artworkType: ThemeArtworkType.sunset,
    ),
  ];

  static CustomTheme get defaultTheme => themes.first;
}
