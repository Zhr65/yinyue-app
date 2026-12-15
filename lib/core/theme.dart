/// 设计令牌与皮肤。
///
/// 默认皮肤「Coda 黑红」直接对齐 Coda 的 Theme.swift：
///   强调色 #EC4949，深色背景用系统黑，页面边距 20，
///   大标题 34pt bold，分区标题 22pt semibold，歌曲行 64pt。
/// 其余皮肤是额外可选项，在设置里切换。
library;

import 'package:flutter/material.dart';

class Tok {
  // ---------- 圆角（Theme.Radius）----------
  static const rBadge = 4.0;
  static const rSmall = 6.0;
  static const rStandard = 8.0;
  static const rLarge = 12.0;
  static const rCover = 22.0; // 封面 / 精选大卡
  static const rPanel = 20.0;

  // ---------- 间距（Theme.Spacing）----------
  static const sMicro = 2.0;
  static const sTight = 4.0;
  static const sSmall = 8.0;
  static const sControl = 12.0;
  static const sComponent = 16.0;
  static const sGroup = 24.0;
  static const sPage = 20.0; // 手机页边距（phonePage）
  static const sSection = 20.0;
  static const sLargeSection = 24.0;
  static const sDiscovery = 32.0; // 推荐页分区节奏

  // ---------- 布局（Theme.Layout）----------
  static const controlHeight = 44.0;
  static const trackRowHeight = 64.0;
  static const trackArtworkSize = 48.0;
  static const cardSize = 178.0; // 横向封面卡
  static const featuredWidth = 250.0;
  static const featuredHeight = 334.0;

  // 玻璃底栏（Theme.Layout.FloatingChrome）
  static const tabBarHeight = 64.0; // 56 内容 + 2×4 内边距
  static const tabBarMargin = 12.0;
  static const tabBarRadius = 32.0;
  static const tabBarBottomMargin = 6.0;
  static const miniPlayerHeight = 52.0;
  static const barSpacing = 8.0;

  // ---------- 歌词排版（AppleMusicLyricsColumn）----------
  static double lyricGap(double fontSize) => 25 * fontSize / 36;

  static const lyricActiveSize = 26.0;
  static const lyricNearSize = 19.0;
  static const lyricFarSize = 17.0;

  // ---------- 动效 ----------
  static const easeOutExpo = Cubic(0.22, 1.0, 0.36, 1.0);
  static const pageSlide = Cubic(0.32, 0.72, 0.0, 1.0);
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
  bool get dark => brightness == Brightness.dark;
}

class Skins {
  /// 默认：完全对齐 Coda 的黑红配色。
  static const coda = SkinSpec(
    id: SkinId.coda,
    name: 'Coda 黑红',
    desc: 'Coda 原版配色：黑底、#EC4949 强调色',
    bg: Color(0xFF000000),
    gradient: null,
    accent: Color(0xFFEC4949),
    accent2: Color(0xFFF85B5B),
    text: Color(0xFFFFFFFF),
    muted: Color(0x99EBEBF5),
    surface: Color(0x0FFFFFFF),
    border: Color(0x1FFFFFFF),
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
    bg: Color(0xFFF2F0EC),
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

    return ThemeData(
      useMaterial3: true,
      brightness: s.brightness,
      scaffoldBackgroundColor: s.bg,
      canvasColor: s.bg,
      colorScheme: scheme,
      textTheme: _textTheme(s.text, s.muted),
      iconTheme: IconThemeData(color: s.text),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: s.text,
        titleTextStyle: TextStyle(
          color: s.text,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            s.dark ? const Color(0xFF2C2C2E) : const Color(0xFF1D1D1F),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: s.border,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.dark ? const Color(0xFF1C1C1E) : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }

  /// Coda 的 iOS 字体层级：pageTitle largeTitle.bold，
  /// sectionTitle title2.semibold，cardTitle headline，secondary subheadline。
  static TextTheme _textTheme(Color fg, Color muted) {
    return TextTheme(
      displaySmall: TextStyle(
          color: fg, fontSize: 34, fontWeight: FontWeight.w700, height: 1.15),
      titleLarge: TextStyle(
          color: fg, fontSize: 22, fontWeight: FontWeight.w600, height: 1.2),
      titleMedium: TextStyle(
          color: fg, fontSize: 22, fontWeight: FontWeight.w700, height: 1.2),
      titleSmall: TextStyle(
          color: fg, fontSize: 15, fontWeight: FontWeight.w600, height: 1.25),
      bodyMedium: TextStyle(color: fg, fontSize: 15, height: 1.4),
      bodyLarge: TextStyle(
          color: fg, fontSize: 15, fontWeight: FontWeight.w500, height: 1.3),
      bodySmall: TextStyle(color: muted, fontSize: 13, height: 1.35),
      labelSmall: TextStyle(color: muted, fontSize: 12, height: 1.3),
      labelMedium: TextStyle(
          color: muted, fontSize: 11, fontWeight: FontWeight.w500),
    );
  }
}
