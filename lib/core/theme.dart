/// 设计令牌。数值取自 Coda 的 Theme.swift 与 GlassSurface.swift。
library;

import 'package:flutter/material.dart';

class Tok {
  // ---------- 颜色 ----------
  static const accent = Color(0xFFEC4949);        // Coda 的网易红
  static const accentDeep = Color(0xFFC92929);

  static const lightBg = Color(0xFFF2F0EC);
  static const darkBg = Color(0xFF0B0B0D);

  // ---------- 圆角（Theme.Radius）----------
  static const rBadge = 4.0;
  static const rSmall = 6.0;
  static const rStandard = 8.0;
  static const rLarge = 12.0;
  static const rCover = 22.0;      // 封面
  static const rPanel = 20.0;

  // ---------- 间距（Theme.Spacing）----------
  static const sMicro = 2.0;
  static const sTight = 4.0;
  static const sSmall = 8.0;
  static const sControl = 12.0;
  static const sComponent = 16.0;
  static const sGroup = 24.0;
  static const sPage = 20.0;       // 手机页边距
  static const sSection = 20.0;
  static const sLargeSection = 24.0;

  // ---------- 布局（Theme.Layout）----------
  static const controlHeight = 44.0;
  static const trackRowHeight = 64.0;
  static const trackArtworkSize = 48.0;

  // 玻璃底栏（Theme.Layout.FloatingChrome）
  static const tabBarHeight = 58.0;
  static const tabBarMargin = 12.0;
  static const tabBarRadius = 29.0;
  static const tabBarBottomMargin = 6.0;

  // ---------- 玻璃材质（GlassSurfaceStyle）----------
  static const glassFaceLight = 0.10;
  static const glassFaceDark = 0.14;
  static const glassHighlightLight = 0.58;
  static const glassHighlightDark = 0.28;

  // ---------- 歌词排版（AppleMusicLyricsColumn）----------
  /// 行距公式：25 * fontSize / 36
  static double lyricGap(double fontSize) => 25 * fontSize / 36;

  static const lyricActiveSize = 26.0;
  static const lyricNearSize = 19.0;
  static const lyricFarSize = 17.0;

  // ---------- 动效曲线 ----------
  static const easeOutExpo = Cubic(0.22, 1.0, 0.36, 1.0);
}

/// 主题构建。
class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? Tok.darkBg : Tok.lightBg;
    final fg = dark ? Colors.white : const Color(0xFF1D1D1F);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Tok.accent,
        brightness: brightness,
      ).copyWith(
        surface: bg,
        primary: Tok.accent,
      ),
      textTheme: _textTheme(fg, dark),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: fg,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.4,
        ),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }

  static TextTheme _textTheme(Color fg, bool dark) {
    final muted = fg.withValues(alpha: dark ? 0.55 : 0.60);
    return TextTheme(
      // pageTitle
      displaySmall: TextStyle(
        color: fg, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15),
      // sectionTitle
      titleLarge: TextStyle(
        color: fg, fontSize: 20, fontWeight: FontWeight.w600, height: 1.2),
      // detailTitle
      titleMedium: TextStyle(
        color: fg, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
      // cardTitle
      titleSmall: TextStyle(
        color: fg, fontSize: 15, fontWeight: FontWeight.w600, height: 1.25),
      // body
      bodyMedium: TextStyle(
        color: fg, fontSize: 14, height: 1.4),
      // trackTitle
      bodyLarge: TextStyle(
        color: fg, fontSize: 15, fontWeight: FontWeight.w500, height: 1.3),
      // secondary
      bodySmall: TextStyle(
        color: muted, fontSize: 12, height: 1.35),
      // caption
      labelSmall: TextStyle(
        color: muted, fontSize: 11, height: 1.3),
      labelMedium: TextStyle(
        color: muted, fontSize: 10, fontWeight: FontWeight.w500),
    );
  }
}
