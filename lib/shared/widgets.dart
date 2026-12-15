/// Coda 风格通用组件，几何与字号对齐 SwiftUI 源码：
///   SectionHeader（Components.swift）
///   CoverCardBody（HomeView.swift）
///   FeaturedCard（FeaturedCard.swift）
///   MusicTrackPanel（TrackListScrollView.swift）
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';

/// 封面图：URL 为空或加载失败时用渐变占位。
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.url,
    this.radius = Tok.rStandard,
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
        color: const Color(0xFF6E6E73).withValues(alpha: 0.35),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            spec.accent.withValues(alpha: 0.30),
            spec.accent2.withValues(alpha: 0.12),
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

/// 封面卡的画：有图用图，没图用生成式渐变画（对应 FlowingMixArtwork）。
class CoverArtwork extends StatelessWidget {
  const CoverArtwork({
    super.key,
    this.url = '',
    this.headline,
    this.radius = Tok.rCover,
    this.seed = 0,
  });

  final String url;
  final String? headline;
  final double radius;
  final int seed;

  static const _palettes = [
    [Color(0xFFEC4949), Color(0xFFC92929)],
    [Color(0xFF3A6BFF), Color(0xFF1E2A78)],
    [Color(0xFF9B4DFF), Color(0xFF4B1D8F)],
    [Color(0xFFFF8A3D), Color(0xFFB23A12)],
    [Color(0xFF1FBFA6), Color(0xFF0B5F58)],
    [Color(0xFFE04F9A), Color(0xFF7A1B4C)],
  ];

  @override
  Widget build(BuildContext context) {
    if (url.isNotEmpty) {
      return CoverArt(url: url, radius: radius, iconSize: 36);
    }
    final colors = _palettes[seed.abs() % _palettes.length];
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
            // 大色块，模拟流体封面
            Positioned(
              left: -40,
              top: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              right: -50,
              bottom: -60,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.14),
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
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        shadows: [
                          Shadow(
                            color: Color(0x1F000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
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

/// 封面卡：方图 + 标题（最多两行）+ 副标题。对应 CoverCardBody。
class CoverCardBody extends StatelessWidget {
  const CoverCardBody({
    super.key,
    required this.title,
    this.subtitle,
    this.url = '',
    this.artworkHeadline,
    this.seed = 0,
    this.size = Tok.cardSize,
    this.onTap,
    this.reserveTitleSpace = true,
    this.badge,
  });

  final String title;
  final String? subtitle;
  final String url;
  final String? artworkHeadline;
  final int seed;
  final double? size;
  final VoidCallback? onTap;
  final bool reserveTitleSpace;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artwork = AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CoverArtwork(
            url: url,
            headline: artworkHeadline,
            seed: seed,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Tok.rCover),
              border: Border.all(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                width: 0.5,
              ),
            ),
          ),
          if (badge != null)
            Positioned(left: 8, top: 8, child: badge!),
        ],
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        artwork,
        const SizedBox(height: Tok.sSmall),
        SizedBox(
          height: reserveTitleSpace ? 40 : null,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge
                ?.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
          ),
        ],
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: size == null
          ? content
          : SizedBox(width: size, child: content),
    );
  }
}

/// 区块标题：22pt semibold，可带强调色 chevron（对应 SectionHeader）。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onAction,
    this.horizontalInset = Tok.sPage,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onAction;
  final double horizontalInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalInset, 0, horizontalInset, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                if (onAction != null) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: spec.accent),
                ],
              ],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: 8),
            Text(subtitle!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// 歌曲行。dense = 推荐页 56pt，普通 = 64pt。
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.track,
    required this.onTap,
    this.dense = false,
    this.index,
    this.showCover = true,
    this.horizontalInset = Tok.sPage - Tok.sControl,
    this.active = false,
  });

  final Track track;
  final VoidCallback onTap;
  final bool dense;
  final int? index;
  final bool showCover;
  final double horizontalInset;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final artwork = dense ? 44.0 : 48.0;
    final height = dense ? 56.0 : 64.0;

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalInset + 12),
          child: Row(
            children: [
              if (index != null)
                SizedBox(
                  width: 24,
                  child: Text(
                    '${index! + 1}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontSize: 14),
                  ),
                )
              else if (showCover) ...[
                SizedBox(
                  width: artwork,
                  height: artwork,
                  child: TrackCover(
                    track: track,
                    radius: Tok.rSmall,
                    iconSize: 20,
                  ),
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
                        fontSize: dense ? 15 : 16,
                        fontWeight: FontWeight.w500,
                        color: active ? spec.accent : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artists,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (track.fee == 1)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    'VIP',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: spec.accent,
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

/// 横向歌曲架：每列 3 行，列宽 = 屏宽 - 8 - 20（对应 Coda MusicTrackPanel）。
class SongShelf extends StatelessWidget {
  const SongShelf({
    super.key,
    required this.tracks,
    required this.onTapTrack,
    this.rows = 3,
  });

  final List<Track> tracks;
  final void Function(Track track) onTapTrack;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final display = tracks.take(rows * 4).toList();
    final rowHeight = 56.0;
    final columnWidth = MediaQuery.of(context).size.width - 8 - 20;
    final columns = (display.length / rows).ceil();

    return SizedBox(
      height: rows * rowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage - Tok.sControl),
        itemCount: columns,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.sGroup),
        itemBuilder: (context, c) {
          final start = c * rows;
          final slice = display.sublist(
            start,
            (start + rows).clamp(0, display.length),
          );
          return SizedBox(
            width: columnWidth,
            child: Column(
              children: [
                for (final t in slice)
                  SongRow(
                    track: t,
                    dense: true,
                    horizontalInset: 0,
                    onTap: () => onTapTrack(t),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 页面大标题：34pt bold，顶部对齐（对应 AppTabRootTitleHeader）。
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topInset = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          Tok.sPage, topInset > 0 ? 6 : 20, Tok.sPage, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.displaySmall,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 占位骨架。
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.radius = Tok.rStandard, this.width, this.height});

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

/// 空状态（对应 EmptyStateView）。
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

/// 平台标记（网易红圆 / QQ 绿圆），对应 PlatformMark。
class ProviderMark extends StatelessWidget {
  const ProviderMark({super.key, this.size = 24, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final c = color ?? spec.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c,
      ),
      child: Center(
        child: Icon(Icons.music_note_rounded,
            size: size * 0.55, color: Colors.white),
      ),
    );
  }
}
