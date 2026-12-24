/// Coda 玻璃底栏：胶囊、选中项 #EC4949、液态玻璃实验增强。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/experimental_preferences.dart';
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
    final exp = context.watch<ExperimentalPreferences>();
    final blurAmt = exp.liquidGlassChrome ? blur + 10 : blur;
    final face = faceOpacity ??
        (exp.liquidGlassChrome ? 0.52 : (spec.dark ? 0.34 : 0.68));
    final radius = BorderRadius.circular(borderRadius);

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blurAmt, sigmaY: blurAmt),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (spec.dark ? Colors.black : Colors.white)
                .withValues(alpha: face),
            gradient: exp.liquidGlassChrome
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.02),
                    ],
                  )
                : null,
            border: Border.all(
              color: Colors.white.withValues(
                  alpha: exp.liquidGlassChrome ? 0.22 : 0.12),
              width: exp.liquidGlassChrome ? 0.9 : 0.6,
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
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: exp.liquidGlassChrome ? 28 : 16,
              offset: const Offset(0, 6),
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

/// Coda 底部胶囊导航。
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
    final inactive = spec.text.withValues(alpha: 0.72);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassSurface(
        borderRadius: Tok.rPill,
        blur: 28,
        shadow: true,
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: SizedBox(
          height: 56,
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
                          i == index ? items[i].activeIcon : items[i].icon,
                          size: 23,
                          color: i == index ? spec.accent : inactive,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: i == index
                                ? FontWeight.w600
                                : FontWeight.w500,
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
