/// 设计令牌与主题 —— 对齐 Coda 的深色 Form 视觉语言。
///
/// 纯黑底 + #EC4949 强调色 + 细微冰蓝光斑；不做多套主题切换。
library;

import 'package:flutter/material.dart';

class Tok {
  static const rBadge = 6.0;
  static const rSmall = 10.0;
  static const rStandard = 12.0;
  static const rIconTile = 10.0;
  static const rCover = 20.0;
  static const rCard = 14.0;
  static const rPanel = 24.0;
  static const rPill = 999.0;

  static const sPage = 20.0;
  static const sPlayer = 24.0;
  static const sSection = 28.0;
  static const sComponent = 16.0;
  static const titleToContent = 12.0;
  static const cardGap = 12.0;
  static const sGroup = 24.0;

  static const controlHeight = 46.0;
  static const trackRowHeight = 62.0;
  static const trackArtworkSize = 46.0;
  static const coverShelfItem = 152.0;
  static const playerCover = 336.0;
  static const playButton = 72.0;
  static const transportButton = 62.0;
  static const toolButton = 44.0;

  static const navHeight = 58.0;
  static const navBottom = 10.0;
  static const miniPlayerHeight = 58.0;
  static const miniCover = 40.0;

  static const easeOutExpo = Cubic(0.22, 1.0, 0.36, 1.0);
  static const easeOutSoft = Cubic(0.16, 1.0, 0.3, 1.0);
  static const pageSlide = Cubic(0.32, 0.72, 0.0, 1.0);
}

enum SkinId { coda }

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
  Color get onAccent => Colors.white;
  Color get field => const Color(0x14FFFFFF);
  Color get elevated => const Color(0xFF121216);
  Color get success => const Color(0xFF4ADE80);
  LinearGradient get accentGradient =>
      LinearGradient(colors: [accent, accent2]);
}

class Skins {
  /// Coda 默认深色：纯黑底、#EC4949 红强调、冰蓝辅光。
  static const coda = SkinSpec(
    id: SkinId.coda,
    name: 'Coda 深色',
    desc: '纯黑底 · #EC4949 强调色',
    bg: Color(0xFF000000),
    gradient: null,
    accent: Color(0xFFEC4949),
    accent2: Color(0xFFFF8A5B),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFF9898A2),
    surface: Color(0x0FFFFFFF),
    border: Color(0x1FFFFFFF),
    brightness: Brightness.dark,
  );

  static const all = <SkinSpec>[coda];

  static SkinSpec of(SkinId id) => coda;
}

class AppTheme {
  static const _fallback = <String>[
    'PingFang SC',
    'Microsoft YaHei',
    'Noto Sans CJK SC',
    'sans-serif',
  ];

  static TextStyle _t(
    Color color, {
    double? size,
    FontWeight? weight,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      fontFamilyFallback: _fallback,
    );
  }

  static TextStyle mono(
    SkinSpec s, {
    double size = 11,
    Color? color,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 1.2,
  }) {
    return TextStyle(
      color: color ?? s.muted,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Roboto Mono', 'Courier New', 'monospace'],
    );
  }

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
      error: const Color(0xFFFF453A),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: s.brightness,
      scaffoldBackgroundColor: s.bg,
      canvasColor: s.bg,
      colorScheme: scheme,
      textTheme: _textTheme(s),
      iconTheme: IconThemeData(color: s.text),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: s.text,
        titleTextStyle: _t(s.text, size: 17, weight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1C1C1E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        activeTrackColor: s.accent,
        inactiveTrackColor: s.text.withValues(alpha: 0.18),
        thumbColor: Colors.white,
        overlayColor: s.accent.withValues(alpha: 0.14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: s.border,
      cardColor: const Color(0xFF0C0C0E),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF101014),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Tok.rPanel)),
        ),
      ),
    );
  }

  static TextTheme _textTheme(SkinSpec s) {
    final fg = s.text;
    final muted = s.muted;
    return TextTheme(
      displaySmall:
          _t(fg, size: 32, weight: FontWeight.w800, height: 1.1, letterSpacing: -0.6),
      headlineSmall:
          _t(fg, size: 26, weight: FontWeight.w800, height: 1.15, letterSpacing: -0.4),
      titleLarge:
          _t(fg, size: 18, weight: FontWeight.w700, height: 1.2, letterSpacing: -0.2),
      titleMedium: _t(fg, size: 16, weight: FontWeight.w600, height: 1.25),
      titleSmall: _t(fg, size: 15, weight: FontWeight.w600, height: 1.3),
      bodyLarge: _t(fg, size: 15, weight: FontWeight.w500, height: 1.35),
      bodyMedium: _t(fg, size: 14, weight: FontWeight.w400, height: 1.4),
      bodySmall: _t(muted, size: 13, weight: FontWeight.w400, height: 1.35),
      labelSmall: _t(muted, size: 12, weight: FontWeight.w500, height: 1.3),
      labelMedium: _t(muted,
          size: 11, weight: FontWeight.w600, height: 1.2, letterSpacing: 0.2),
    );
  }
}
