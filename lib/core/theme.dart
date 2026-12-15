/// 设计令牌与皮肤。
///
/// 皮肤（SkinSpec）决定整套界面的气质：背景、强调色、文字色、玻璃质感。
/// 用户可以在设置里随时切换，选择会持久化。
library;

import 'package:flutter/material.dart';

class Tok {
  // ---------- 圆角（Theme.Radius）----------
  static const rBadge = 4.0;
  static const rSmall = 6.0;
  static const rStandard = 8.0;
  static const rLarge = 12.0;
  static const rCover = 22.0; // 封面
  static const rPanel = 20.0;

  // ---------- 间距（Theme.Spacing）----------
  static const sMicro = 2.0;
  static const sTight = 4.0;
  static const sSmall = 8.0;
  static const sControl = 12.0;
  static const sComponent = 16.0;
  static const sGroup = 24.0;
  static const sPage = 20.0; // 手机页边距
  static const sSection = 20.0;
  static const sLargeSection = 24.0;

  // ---------- 布局（Theme.Layout）----------
  static const controlHeight = 44.0;
  static const trackRowHeight = 64.0;
  static const trackArtworkSize = 48.0;

  // 玻璃底栏（Theme.Layout.FloatingChrome）
  static const tabBarHeight = 52.0;
  static const tabBarMargin = 16.0;
  static const tabBarRadius = 29.0;
  static const tabBarBottomMargin = 8.0;

  // ---------- 歌词排版（AppleMusicLyricsColumn）----------
  /// 行距公式：25 * fontSize / 36
  static double lyricGap(double fontSize) => 25 * fontSize / 36;

  static const lyricActiveSize = 26.0;
  static const lyricNearSize = 19.0;
  static const lyricFarSize = 17.0;

  // ---------- 动效曲线 ----------
  static const easeOutExpo = Cubic(0.22, 1.0, 0.36, 1.0);
}

enum SkinId { coda, neon, light }

/// 一套皮肤的完整视觉参数。
class SkinSpec {
  final SkinId id;
  final String name;
  final String desc;
  final Color bg;
  final List<Color>? gradient;
  final Color accent;
  final Color accent2;
  final Color text;
  final Color muted;
  final Color surface;
  final Color border;
  final Brightness brightness;

  const SkinSpec({
    required this.id,
    required this.name,
    required this.desc,
    required this.bg,
    required this.gradient,
    required this.accent,
    required this.accent2,
    required this.text,
    required this.muted,
    required this.surface,
    required this.border,
    required this.brightness,
  });

  bool get hasGradient => gradient != null;
}

class Skins {
  static const coda = SkinSpec(
    id: SkinId.coda,
    name: 'Coda 黑红',
    desc: '黑底红调，克制而高级',
    bg: Color(0xFF0B0B0D),
    gradient: null,
    accent: Color(0xFFEC4949),
    accent2: Color(0xFFFF8A5B),
    text: Colors.white,
    muted: Color(0xB3FFFFFF),
    surface: Color(0x14FFFFFF),
    border: Color(0x2BFFFFFF),
    brightness: Brightness.dark,
  );

  static const neon = SkinSpec(
    id: SkinId.neon,
    name: '霓虹流体',
    desc: '蓝紫渐变，封面驱动的光效',
    bg: Color(0xFF07031A),
    gradient: [
      Color(0xFF0B0326),
      Color(0xFF04122E),
      Color(0xFF1A052E),
    ],
    accent: Color(0xFF00E5FF),
    accent2: Color(0xFFFF2BD6),
    text: Color(0xFFF5F3FF),
    muted: Color(0x99E6E1FF),
    surface: Color(0x14FFFFFF),
    border: Color(0x33FFFFFF),
    brightness: Brightness.dark,
  );

  static const light = SkinSpec(
    id: SkinId.light,
    name: '暖白日光',
    desc: '米白底橙色点缀，白天不累眼',
    bg: Color(0xFFF4F1EA),
    gradient: null,
    accent: Color(0xFFFF5A36),
    accent2: Color(0xFFFFB03A),
    text: Color(0xFF1D1D1F),
    muted: Color(0x991D1D1F),
    surface: Color(0x0D000000),
    border: Color(0x1F000000),
    brightness: Brightness.light,
  );

  static const all = <SkinSpec>[coda, neon, light];

  static SkinSpec of(SkinId id) {
    switch (id) {
      case SkinId.coda:
        return coda;
      case SkinId.neon:
        return neon;
      case SkinId.light:
        return light;
    }
  }
}

/// 主题构建：一套 ThemeData 对应一个皮肤。
class AppTheme {
  static ThemeData of(SkinSpec s) {
    final scheme = ColorScheme.fromSeed(
      seedColor: s.accent,
      brightness: s.brightness,
    ).copyWith(
      primary: s.accent,
      onPrimary: Colors.white,
      secondary: s.accent2,
      surface: s.bg,
      onSurface: s.text,
    );

    final dark = s.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: s.brightness,
      scaffoldBackgroundColor: s.bg,
      colorScheme: scheme,
      textTheme: _textTheme(s.text, s.muted),
      iconTheme: IconThemeData(color: s.text),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: s.text,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? const Color(0xFF2A2A30) : const Color(0xFF1D1D1F),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: s.border,
    );
  }

  static TextTheme _textTheme(Color fg, Color muted) {
    return TextTheme(
      // pageTitle
      displaySmall: TextStyle(
          color: fg, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15),
      // sectionTitle
      titleLarge: TextStyle(
          color: fg, fontSize: 20, fontWeight: FontWeight.w700, height: 1.2),
      // detailTitle
      titleMedium: TextStyle(
          color: fg, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
      // cardTitle
      titleSmall: TextStyle(
          color: fg, fontSize: 15, fontWeight: FontWeight.w600, height: 1.25),
      // body
      bodyMedium: TextStyle(color: fg, fontSize: 14, height: 1.4),
      // trackTitle
      bodyLarge: TextStyle(
          color: fg, fontSize: 15, fontWeight: FontWeight.w500, height: 1.3),
      // secondary
      bodySmall: TextStyle(color: muted, fontSize: 12, height: 1.35),
      // caption
      labelSmall: TextStyle(color: muted, fontSize: 11, height: 1.3),
      labelMedium: TextStyle(
          color: muted, fontSize: 10, fontWeight: FontWeight.w500),
    );
  }
}
