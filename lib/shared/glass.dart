/// 玻璃态表面。移植 Coda 的 GlassSurface.swift。
///
/// Coda 的做法：
///   1. 底层材质（.ultraThinMaterial）
///   2. 半透明白/黑填充（light .10 / dark .14）
///   3. 斜向高光渐变
///   4. 1px 渐变描边（light .58 / dark .28）
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Tok.rPanel,
    this.blur = 24,
    this.faceOpacity,
    this.padding,
    this.margin,
  });

  final Widget child;
  final double borderRadius;
  final double blur;

  /// 覆盖默认的面透明度
  final double? faceOpacity;
  final EdgeInsets? padding;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final face = faceOpacity ??
        (dark ? Tok.glassFaceDark : Tok.glassFaceLight);
    final hi = dark ? Tok.glassHighlightDark : Tok.glassHighlightLight;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: (dark ? Colors.white : Colors.white).withValues(alpha: face),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: hi * 0.30),
                  Colors.white.withValues(alpha: 0.01),
                  Colors.black.withValues(alpha: dark ? 0.06 : 0.02),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: hi * 0.42),
                width: 0.5,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 底部 Tab 栏。三个关键参数来自 Coda：
///   高度 58 / 圆角 29 / 距底 6（+ 安全区）
class GlassTabBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final active = dark ? Colors.white : const Color(0xFF1D1D1F);
    final inactive = active.withValues(alpha: 0.42);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Tok.tabBarMargin,
        0,
        Tok.tabBarMargin,
        bottomInset + Tok.tabBarBottomMargin,
      ),
      child: GlassSurface(
        borderRadius: Tok.tabBarRadius,
        blur: 28,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: SizedBox(
          height: Tok.tabBarHeight,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _TabButton(
                    item: items[i],
                    selected: i == index,
                    activeColor: active,
                    inactiveColor: inactive,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.0 : 0.94,
            duration: const Duration(milliseconds: 220),
            curve: Tok.easeOutExpo,
            child: Icon(
              selected ? item.activeIcon : item.icon,
              size: 21,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
