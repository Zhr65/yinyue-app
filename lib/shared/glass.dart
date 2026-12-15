/// 玻璃态表面与底部悬浮胶囊导航。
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
    this.faceOpacity,
    this.padding,
    this.margin,
    this.borderColor,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final double? faceOpacity;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final dark = spec.brightness == Brightness.dark;
    final face = faceOpacity ?? (dark ? 0.14 : 0.55);
    final hi = dark ? 0.28 : 0.58;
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
              color: (dark ? Colors.black : Colors.white).withValues(alpha: face),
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
                color: borderColor ?? Colors.white.withValues(alpha: hi * 0.42),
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

/// 底部悬浮玻璃导航：整体一个胶囊，选中项内部再有一层强调胶囊。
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
    final spec = SkinScope.of(context);
    final dark = spec.brightness == Brightness.dark;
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
        blur: 30,
        faceOpacity: dark ? 0.18 : 0.62,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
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
                    accent: spec.accent,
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
    required this.accent,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Tok.easeOutExpo,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: selected
              ? accent.withValues(alpha: 0.20)
              : Colors.transparent,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? item.activeIcon : item.icon, size: 21, color: color),
            const SizedBox(height: 2),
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
      ),
    );
  }
}
