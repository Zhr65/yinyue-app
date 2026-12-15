/// 玻璃态表面与底部悬浮导航，对齐 Coda 的 GlassSurface.swift / GlassTabBar.swift：
///
/// 玻璃配方（LegacyGlassBackground）：
///   1. 底层 .ultraThinMaterial（这里用 BackdropFilter 模糊 + 半透明填充）
///   2. 面色：light 0.10 / dark 0.14
///   3. 斜向高光：白 0.18/0.07 → 0.01 → 黑 0.02/0.06
///   4. 1px 渐变描边：白 0.58/0.28 → 0.04/0.10 → 0.30/0.14
///
/// 底栏（GlassTabBar）：
///   内容高 56 + 4 内边距；选中胶囊 white 0.10 / black 0.075；
///   图标 23pt semibold，文字 10pt semibold；选中强调色，未选中 0.8。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/skin_scope.dart';
import '../core/theme.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Tok.rPanel,
    this.blur = 24,
    this.padding,
    this.margin,
    this.shadow = false,
    this.faceOpacity,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final bool shadow;
  final double? faceOpacity;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final dark = spec.dark;
    final face = faceOpacity ?? (dark ? 0.14 : 0.10);
    final hi = dark ? 0.28 : 0.58;
    final radius = BorderRadius.circular(borderRadius);

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? Colors.black : Colors.white).withValues(alpha: face),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: dark ? 0.07 : 0.18),
                Colors.white.withValues(alpha: 0.01),
                Colors.black.withValues(alpha: dark ? 0.06 : 0.02),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: hi * 0.42),
              width: 0.6,
            ),
          ),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      ),
    );

    if (shadow) {
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.22 : 0.09),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: surface,
      );
    }

    return Container(margin: margin, child: surface);
  }
}

class GlassTabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const GlassTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// 底部悬浮胶囊导航：选中胶囊会随切换滑动。
class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.items,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<GlassTabItem> items;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> {
  static const _innerInset = 4.0;
  static const _contentHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final dark = spec.dark;
    final inactive = spec.text.withValues(alpha: 0.8);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Tok.tabBarMargin,
        0,
        Tok.tabBarMargin,
        Tok.tabBarBottomMargin,
      ),
      child: GlassSurface(
        borderRadius: 999,
        blur: 30,
        shadow: true,
        padding: const EdgeInsets.all(_innerInset),
        child: SizedBox(
          height: _contentHeight,
          child: LayoutBuilder(
            builder: (context, box) {
              final count = widget.items.length;
              final cellW = box.maxWidth / count;
              final selected = widget.index.clamp(0, count - 1);
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutBack,
                    left: selected * cellW,
                    top: 0,
                    width: cellW,
                    height: _contentHeight,
                    child: Padding(
                      padding: const EdgeInsets.all(0),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.white.withValues(alpha: 0.10)
                              : Colors.black.withValues(alpha: 0.075),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onChanged(i),
                            child: SizedBox(
                              height: _contentHeight,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    i == widget.index
                                        ? widget.items[i].activeIcon
                                        : widget.items[i].icon,
                                    size: 23,
                                    color: i == widget.index
                                        ? spec.accent
                                        : inactive,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    widget.items[i].label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: i == widget.index
                                          ? spec.accent
                                          : inactive,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
