/// 通用小组件：封面、歌曲行、区块标题、渐隐背景。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';

/// 封面图：统一处理空 URL、加载失败、占位。
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.track,
    this.size,
    this.radius = 10,
    this.iconSize = 20,
  });

  final Track track;
  final double? size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final api = context.read<MusicApi>();
    final url = api.coverUrl(track.coverURL);
    final spec = SkinScope.of(context);
    final accent = spec.accent;

    Widget placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.55),
            accent.withValues(alpha: 0.22),
          ],
        ),
      ),
      child: Center(
        child: Icon(Icons.music_note_rounded,
            size: iconSize, color: Colors.white.withValues(alpha: 0.7)),
      ),
    );

    final child = url.isEmpty
        ? placeholder
        : Image.network(
            url,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => placeholder,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : placeholder,
          );

    final img = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: size == null
          ? child
          : SizedBox(width: size, height: size, child: child),
    );
    return img;
  }
}

class TokAccent {
  static const fallback = Color(0xFFEC4949);
}

/// 区块标题：左侧粗体标题，右侧可选的“更多”。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tok.sPage, 24, Tok.sPage, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(title, style: theme.textTheme.titleLarge),
          ),
          if (action != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
                child: Text(
                  action!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 歌曲行。
class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.onTap,
    this.leading,
    this.trailing,
    this.highlight = false,
    this.showCover = true,
  });

  final Track track;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool highlight;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 62,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          child: Row(
            children: [
              if (leading != null)
                SizedBox(width: 28, child: Center(child: leading))
              else if (showCover) ...[
                CoverImage(track: track, size: 46, radius: 8),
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
                        color: highlight ? theme.colorScheme.primary : null,
                        fontWeight: highlight ? FontWeight.w700 : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Tok.sSmall),
              trailing ??
                  Icon(Icons.play_arrow_rounded,
                      size: 22,
                      color: theme.textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.5)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 页面顶部大标题。
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topInset = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          Tok.sPage, topInset > 0 ? 12 : 24, Tok.sPage, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.displaySmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 简单的空状态。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.hint,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final String? action;
  final VoidCallback? onAction;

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
                size: 42,
                color: theme.textTheme.bodySmall?.color
                    ?.withValues(alpha: 0.35)),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall),
            if (hint != null) ...[
              const SizedBox(height: 6),
              Text(hint!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall),
            ],
            if (action != null) ...[
              const SizedBox(height: 14),
              TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}
