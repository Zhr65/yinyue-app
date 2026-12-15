/// 底部导航 + 玻璃表面。
///
/// TuneFree 4.3.9：底部 4 个 tab（探索 / 资料库 / 我的 / 搜索），
/// 选中项图标+文字用品红色 #FF375F，未选中为白色 0.8。
/// 迷你播放条是玻璃胶囊，取当前封面主色染色。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/skin_scope.dart';
import '../core/theme.dart';

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Tok.rCard,
    this.blur = 24,
    this.padding,
    this.margin,
    this.shadow = false,
    this.faceOpacity,
    this.tintColor,
  });

  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final bool shadow;
  final double? faceOpacity;
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final dark = spec.dark;
    final face = faceOpacity ?? (dark ? 0.14 : 0.10);
    final radius = BorderRadius.circular(borderRadius);

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? Colors.black : Colors.white).withValues(alpha: face),
            gradient: tintColor != null
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tintColor!.withValues(alpha: dark ? 0.30 : 0.12),
                      tintColor!.withValues(alpha: 0.02),
                    ],
                  )
                : null,
            border: Border.all(
              color: Colors.white.withValues(
                alpha: dark ? 0.14 : 0.20,
              ),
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

/// 底部 4 tab 导航（等宽、无独立胶囊背景，整条玻璃）。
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
    final inactive = spec.text.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tok.sPage,
        0,
        Tok.sPage,
        Tok.navBottom,
      ),
      child: GlassSurface(
        borderRadius: Tok.rPill,
        blur: 28,
        shadow: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: SizedBox(
          height: Tok.navHeight,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          i == index
                              ? items[i].activeIcon
                              : items[i].icon,
                          size: 23,
                          color: i == index ? spec.accent : inactive,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: i == index ? spec.accent : inactive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
