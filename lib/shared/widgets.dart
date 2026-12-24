/// 通用组件 —— 「声场 / Sonic Crate」风格：
/// 小圆角封面、极细分隔线、等宽编号、方形图标按钮。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/experimental_preferences.dart';
import '../core/models.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';

/// 等宽标签（编号、平台代码、英文 overline）。
class MonoLabel extends StatelessWidget {
  const MonoLabel(
    this.text, {
    super.key,
    this.color,
    this.size = 11,
    this.weight = FontWeight.w600,
    this.letterSpacing = 1.2,
  });

  final String text;
  final Color? color;
  final double size;
  final FontWeight weight;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTheme.mono(
        spec,
        size: size,
        color: color ?? spec.muted,
        weight: weight,
        letterSpacing: letterSpacing,
      ),
    );
  }
}

/// 封面图：URL 为空或失败时用渐变占位。
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.url,
    this.radius = Tok.rStandard,
    this.iconSize = 24,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.dynamicEffect = false,
  });

  final String url;
  final double radius;
  final double iconSize;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final bool dynamicEffect;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            spec.accent.withValues(alpha: 0.22),
            spec.accent2.withValues(alpha: 0.12),
            const Color(0xFF171B21),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          size: iconSize,
          color: Colors.white.withValues(alpha: 0.55),
        ),
      ),
    );

    final child = url.isEmpty
        ? placeholder
        : Image.network(
            url,
            fit: fit,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => placeholder,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : placeholder,
          );

    final exp = context.watch<ExperimentalPreferences>();
    final animate = dynamicEffect && exp.dynamicArtwork && url.isNotEmpty;

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(radius),
      child: animate
          ? Stack(
              fit: StackFit.expand,
              children: [
                child,
                const _ArtworkSheen(),
              ],
            )
          : child,
    );
  }
}

/// 动态歌曲封面：缓慢扫过的柔光带（实验性效果）。
class _ArtworkSheen extends StatefulWidget {
  const _ArtworkSheen();

  @override
  State<_ArtworkSheen> createState() => _ArtworkSheenState();
}

class _ArtworkSheenState extends State<_ArtworkSheen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.4 + t * 2.8, -0.6),
                end: Alignment(-0.6 + t * 2.8, 0.6),
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.13),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 从 Track 取封面。
class TrackCover extends StatelessWidget {
  const TrackCover({
    super.key,
    required this.track,
    this.radius = Tok.rStandard,
    this.iconSize = 24,
  });

  final Track track;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final api = context.read<MusicApi>();
    return CoverArt(
      url: api.coverUrl(track.coverURL),
      radius: radius,
      iconSize: iconSize,
    );
  }
}

/// 品牌渐变占位卡（保留给无封面场景）。
class BrandArtwork extends StatelessWidget {
  const BrandArtwork({
    super.key,
    this.variant = 0,
    this.headline,
    this.radius = Tok.rCard,
  });

  final int variant;
  final String? headline;
  final double radius;

  static const _palettes = [
    [Color(0xFF3E5B3A), Color(0xFF141C18)],
    [Color(0xFF2F3E7A), Color(0xFF10131F)],
    [Color(0xFF7A3A2F), Color(0xFF1F1210)],
    [Color(0xFF5D3B73), Color(0xFF17121D)],
    [Color(0xFF1F5D5A), Color(0xFF0D1716)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _palettes[variant.abs() % _palettes.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              right: -38,
              bottom: -46,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 18,
                  ),
                ),
              ),
            ),
            Center(
              child: Icon(
                Icons.album_rounded,
                size: 56,
                color: Colors.white.withValues(alpha: 0.28),
              ),
            ),
            if (headline != null)
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: MonoLabel(headline!,
                    color: Colors.white.withValues(alpha: 0.88), size: 11),
              ),
          ],
        ),
      ),
    );
  }
}

/// 封面卡：方图 + 标题 + 副标题，可轻微旋转（唱片收纳盒感）。
class CoverCard extends StatelessWidget {
  const CoverCard({
    super.key,
    required this.title,
    this.subtitle,
    this.url = '',
    this.onTap,
    this.size = Tok.coverShelfItem,
    this.number,
    this.angle = 0,
  });

  final String title;
  final String? subtitle;
  final String url;
  final VoidCallback? onTap;
  final double size;
  final String? number;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final card = SizedBox(
      width: size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Tok.rStandard),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: CoverArt(url: url, radius: Tok.rStandard, iconSize: 28),
              ),
              if (number != null)
                Positioned(
                  left: 7,
                  top: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      number!,
                      style: AppTheme.mono(spec,
                          size: 9,
                          color: Colors.white.withValues(alpha: 0.86),
                          letterSpacing: 0.8),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(fontSize: 13.5),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
    if (angle == 0) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: card,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform.rotate(angle: angle, child: card),
    );
  }
}

/// 分区标题：主标题 + 细线 + 右侧文字操作，可选编号。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.number,
    this.action,
    this.onAction,
    this.horizontalInset = Tok.sPage,
  });

  final String title;
  final String? number;
  final String? action;
  final VoidCallback? onAction;
  final double horizontalInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalInset),
      child: Row(
        children: [
          if (number != null) ...[
            MonoLabel(number!, color: spec.accent, size: 11.5),
            const SizedBox(width: 9),
          ],
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1,
              color: spec.border.withValues(alpha: 0.7),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    action!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: spec.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 1),
                  Icon(Icons.chevron_right_rounded,
                      size: 15, color: spec.muted),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 歌曲行：细线分隔、方形小封面、可带等宽序号 / 来源 / VIP。
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.track,
    required this.onTap,
    this.index,
    this.active = false,
    this.trailing,
    this.showSource = false,
    this.horizontalInset = Tok.sPage,
    this.showDivider = true,
  });

  final Track track;
  final VoidCallback onTap;
  final int? index;
  final bool active;
  final Widget? trailing;
  final bool showSource;
  final double horizontalInset;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: horizontalInset, vertical: 8),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom: BorderSide(
                      color: spec.border.withValues(alpha: 0.55),
                      width: 0.6,
                    ),
                  )
                : null,
          ),
          child: Row(
            children: [
              if (index != null) ...[
                SizedBox(
                  width: 28,
                  child: Text(
                    '${(index ?? 0) + 1}'.padLeft(2, '0'),
                    style: AppTheme.mono(
                      spec,
                      size: 11,
                      color: active ? spec.accent : spec.muted,
                      weight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              SizedBox(
                width: Tok.trackArtworkSize,
                height: Tok.trackArtworkSize,
                child: TrackCover(
                  track: track,
                  radius: Tok.rSmall,
                  iconSize: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: active ? spec.accent : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              if (showSource)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: MonoLabel(
                    track.sourceName.toUpperCase(),
                    size: 8.5,
                    letterSpacing: 0.6,
                    color: spec.muted.withValues(alpha: 0.75),
                  ),
                ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: trailing,
                )
              else if (active)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Icon(Icons.graphic_eq_rounded,
                      size: 15, color: spec.accent),
                )
              else if (track.fee == 1)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: spec.accent.withValues(alpha: 0.55),
                        width: 0.7,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      'VIP',
                      style: AppTheme.mono(spec,
                          size: 8,
                          color: spec.accent,
                          weight: FontWeight.w700,
                          letterSpacing: 0.4),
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

/// 页面大标题：等宽 overline + 粗标题 + 副标题。
class PageTitle extends StatelessWidget {
  const PageTitle(
    this.title, {
    super.key,
    this.overline,
    this.subtitle,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? overline;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final topInset = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          Tok.sPage, topInset + 14, Tok.sPage, Tok.sComponent),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (overline != null) ...[
                  MonoLabel(overline!, color: spec.accent, size: 10.5),
                  const SizedBox(height: 6),
                ],
                Text(title, style: theme.textTheme.headlineSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 5),
                  Text(subtitle!, style: theme.textTheme.labelSmall),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// 方形圆角图标按钮（替代 TuneFree 的圆形按钮）。
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.color,
    this.filled = true,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final c = color ?? spec.text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Tok.rIconTile),
          color: filled ? spec.surface : Colors.transparent,
          border: filled
              ? Border.all(color: spec.border, width: 0.7)
              : null,
        ),
        child: Icon(icon, size: size * 0.48, color: c),
      ),
    );
  }
}

/// 空状态。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: spec.surface,
                borderRadius: BorderRadius.circular(Tok.rCard),
                border: Border.all(color: spec.border, width: 0.7),
              ),
              child: Icon(icon, size: 26, color: spec.muted),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 7),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: spec.accent,
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 骨架占位（呼吸感）。
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.radius = Tok.rCard,
    this.width,
    this.height,
  });

  final double radius;
  final double? width;
  final double? height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06);
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}
