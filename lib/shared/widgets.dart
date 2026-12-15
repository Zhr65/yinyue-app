/// TuneFree 风格通用组件（按 4.3.9 实测规格）：
///   卡片圆角 12，封面圆角 10，封面卡 186dp，
///   分区标题 17 bold，卡片标题 16 semibold，副标题 14/0.6。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';

/// 封面图：URL 为空或失败时用渐变占位。
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.url,
    this.radius = Tok.rCard,
    this.iconSize = 24,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double radius;
  final double iconSize;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            spec.accent.withValues(alpha: 0.30),
            spec.accent2.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Center(
        child: Icon(Icons.music_note,
            size: iconSize, color: Colors.white.withValues(alpha: 0.45)),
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

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: child,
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

/// 固定品牌渐变大卡背景（对应 TuneFree 每日推荐运营位）。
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
    [Color(0xFFE52A69), Color(0xFF8E1038)], // 品红
    [Color(0xFF1550CB), Color(0xFF0A2472)], // 蓝
    [Color(0xFFFF7A3D), Color(0xFFC93A12)], // 橙
    [Color(0xFF9B4DFF), Color(0xFF4B1D8F)], // 紫
    [Color(0xFF1FBFA6), Color(0xFF0B5F58)], // 青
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
              right: -40,
              top: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              left: -50,
              bottom: -70,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.12),
                ),
              ),
            ),
            if (headline != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      headline!,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 封面卡：186dp 方图 + 标题 + 副标题，圆角 12。
class CoverCard extends StatelessWidget {
  const CoverCard({
    super.key,
    required this.title,
    this.subtitle,
    this.url = '',
    this.variant = 0,
    this.headline,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String url;
  final int variant;
  final String? headline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Tok.rCard),
          child: SizedBox(
            width: Tok.coverShelfItem,
            height: Tok.coverShelfItem,
            child: url.isNotEmpty
                ? CoverArt(url: url, radius: 0, iconSize: 36)
                : BrandArtwork(variant: variant, headline: headline, radius: 0),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: Tok.coverShelfItem,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          SizedBox(
            width: Tok.coverShelfItem,
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }
}

/// 分区标题：17 bold，可选「往期」胶囊按钮。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.horizontalInset = Tok.sPage,
  });

  final String title;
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
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (action != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: spec.surface,
                  borderRadius: BorderRadius.circular(Tok.rPill),
                  border: Border.all(color: spec.border, width: 0.5),
                ),
                child: Text(
                  action!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontSize: 13, color: spec.text),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 歌曲行：60dp，封面 46。
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.track,
    required this.onTap,
    this.index,
    this.active = false,
    this.trailing,
  });

  final Track track;
  final VoidCallback onTap;
  final int? index;
  final bool active;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: Tok.trackRowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Row(
            children: [
              if (index != null)
                SizedBox(
                  width: 26,
                  child: Text(
                    '${index! + 1}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                )
              else ...[
                SizedBox(
                  width: Tok.trackArtworkSize,
                  height: Tok.trackArtworkSize,
                  child: TrackCover(track: track, radius: Tok.rSmall, iconSize: 20),
                ),
                const SizedBox(width: Tok.sControl),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: active ? spec.accent : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              trailing ??
                  (track.fee == 1
                      ? Text('VIP',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: spec.accent,
                          ))
                      : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
  }
}

/// 页面标题（17 semibold，居中在内容顶部）。
class PageTitle extends StatelessWidget {
  const PageTitle(
    this.title, {
    super.key,
    this.leading,
    this.trailing,
    this.center = false,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topInset = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          Tok.sPage, topInset + 8, Tok.sPage, Tok.sComponent),
      child: Row(
        children: [
          if (leading != null) leading! else const SizedBox(width: 44),
          Expanded(
            child: Text(
              title,
              textAlign: center ? TextAlign.center : TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (trailing != null) trailing! else const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// 圆形图标按钮（44dp）。
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.color,
    this.filled = false,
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
          shape: BoxShape.circle,
          color: filled ? spec.surface : Colors.transparent,
          border: filled ? Border.all(color: spec.border, width: 0.5) : null,
        ),
        child: Icon(icon, size: size * 0.5, color: c),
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
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 40,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// 骨架占位。
class Skeleton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
