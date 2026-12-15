/// 设计令牌与皮肤。
///
/// 默认皮肤「TuneFree 品红」按 TuneFree 4.3.9 实测反推：
///   强调色 #FF375F，卡片圆角 12，封面圆角 10，页面边距 20，
///   播放器边距 28，分区间距 28，底部导航高 50。
/// 其余皮肤可在设置里切换，选择持久化。
library;

import 'package:flutter/material.dart';

class Tok {
  // ---------- 圆角（TuneFree 紧凑体系）----------
  static const rBadge = 4.0;
  static const rSmall = 6.0;
  static const rStandard = 8.0;
  static const rIconTile = 8.0;
  static const rCover = 10.0; // 播放器大封面
  static const rCard = 12.0; // 大图卡、封面卡、设置分组（统一）
  static const rPanel = 12.0;
  static const rPill = 25.0; // 底部胶囊 = 高度/2

  // ---------- 间距 ----------
  static const sMicro = 2.0;
  static const sTight = 4.0;
  static const sSmall = 8.0;
  static const sControl = 12.0;
  static const sComponent = 16.0;
  static const sGroup = 24.0;
  static const sPage = 20.0; // 列表页左右边距
  static const sPlayer = 28.0; // 播放器页左右边距
  static const sSection = 28.0; // 一级分区间距
  static const sLargeSection = 28.0;
  static const titleToContent = 12.0; // 分区标题到内容
  static const cardGap = 12.0; // 横向卡片间距
  static const groupGap = 19.0; // 设置页分组间距

  // ---------- 尺寸 ----------
  static const controlHeight = 44.0;
  static const trackRowHeight = 60.0;
  static const trackArtworkSize = 46.0;
  static const coverShelfItem = 186.0; // 横滑封面卡
  static const playerCover = 341.0; // 播放器大封面
  static const playButton = 80.0; // 主播放按钮
  static const transportButton = 64.0;
  static const toolButton = 44.0;

  // ---------- 底部导航 ----------
  static const navHeight = 50.0;
  static const navCircle = 50.0;
  static const miniPlayerHeight = 50.0;
  static const miniCover = 28.0;
  static const navBottom = 16.0;

  // ---------- 动效 ----------
  static const easeOutExpo = Cubic(0.22, 1.0, 0.36, 1.0);
  static const pageSlide = Cubic(0.32, 0.72, 0.0, 1.0);
}

enum SkinId { tunefree, coda, neon, light }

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
  /// 默认：TuneFree 4.3.9 品红。
  static const tunefree = SkinSpec(
    id: SkinId.tunefree,
    name: 'TuneFree 品红',
    desc: 'TuneFree 4.3.9 原版配色 · 品红流体',
    bg: Color(0xFF141214),
    gradient: [
      Color(0xFF1A1418),
      Color(0xFF241A20),
      Color(0xFF121418),
    ],
    accent: Color(0xFFFF375F),
    accent2: Color(0xFFFF6B8A),
    text: Color(0xFFFFFFFF),
    muted: Color(0x99FFFFFF),
    surface: Color(0x0DFFFFFF),
    border: Color(0x1FFFFFFF),
    brightness: Brightness.dark,
  );

  static const coda = SkinSpec(
    id: SkinId.coda,
    name: 'Coda 黑红',
    desc: '纯黑底、#EC4949 强调色',
    bg: Color(0xFF000000),
    gradient: null,
    accent: Color(0xFFEC4949),
    accent2: Color(0xFFFF8A5B),
    text: Color(0xFFFFFFFF),
    muted: Color(0x99EBEBF5),
    surface: Color(0x0FFFFFFF),
    border: Color(0x2BFFFFFF),
    brightness: Brightness.dark,
  );

  static const neon = SkinSpec(
    id: SkinId.neon,
    name: '霓虹流体',
    desc: '蓝紫渐变，青/粉强调色',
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
    accent: Color(0xFFFF375F),
    accent2: Color(0xFFFF8A5B),
    text: Color(0xFF1D1D1F),
    muted: Color(0x991D1D1F),
    surface: Color(0x0D000000),
    border: Color(0x1F000000),
    brightness: Brightness.light,
  );

  static const all = <SkinSpec>[tunefree, coda, neon, light];

  static SkinSpec of(SkinId id) {
    switch (id) {
      case SkinId.tunefree:
        return tunefree;
      case SkinId.coda:
        return coda;
      case SkinId.neon:
        return neon;
      case SkinId.light:
        return light;
    }
  }
}

/// 主题构建。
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

  static TextTheme _textTheme(Color fg, Color muted) {
    return TextTheme(
      // 页面标题 17 semibold
      displaySmall: TextStyle(
          color: fg, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15),
      headlineSmall: TextStyle(
          color: fg, fontSize: 17, fontWeight: FontWeight.w600, height: 1.2),
      // 分区标题 17 bold
      titleLarge: TextStyle(
          color: fg, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
      titleMedium: TextStyle(
          color: fg, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2),
      // 卡片标题 16 semibold
      titleSmall: TextStyle(
          color: fg, fontSize: 16, fontWeight: FontWeight.w600, height: 1.25),
      bodyMedium: TextStyle(color: fg, fontSize: 14, height: 1.4),
      bodyLarge: TextStyle(
          color: fg, fontSize: 16, fontWeight: FontWeight.w500, height: 1.3),
      // 副标题 14 / 0.6
      bodySmall: TextStyle(color: muted, fontSize: 14, height: 1.35),
      // 元信息 13 / 0.55
      labelSmall: TextStyle(color: muted, fontSize: 13, height: 1.3),
      labelMedium: TextStyle(
          color: muted, fontSize: 11, fontWeight: FontWeight.w500),
    );
  }
}
