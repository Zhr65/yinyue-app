/// 推荐页（Coda 风格首页）。
///
/// 内容来自本地音乐库（最近播放 / 我喜欢的音乐）+ 快捷入口（直接触发搜索）。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/library.dart';
import '../core/models.dart';
import '../core/player.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';
import 'player_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final library = context.watch<LibraryController>();
    final player = context.read<PlayerService>();

    final recent = library.recent;
    final liked = library.liked;

    return Container(
      decoration: BoxDecoration(
        color: spec.bg,
        gradient: spec.hasGradient
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: spec.gradient!,
              )
            : null,
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageTitle('推荐', subtitle: '为你准备的音乐'),

          // 专属精选推荐大卡片
          Padding(
            padding: const EdgeInsets.fromLTRB(Tok.sPage, 8, Tok.sPage, 0),
            child: _HeroCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SearchScreen(),
                  ),
                );
              },
            ),
          ),

          // 最近播放
          if (recent.isNotEmpty) ...[
            const SectionHeader(title: '最近播放', action: '查看全部'),
            SizedBox(
              height: 178,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
                itemCount: recent.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, i) {
                  final t = recent[i];
                  return _CoverCard(
                    track: t,
                    onTap: () {
                      player.playTrack(t, context: recent);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => const PlayerScreen(),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],

          // 我喜欢的音乐
          if (liked.isNotEmpty) ...[
            SectionHeader(title: '我喜欢的音乐', action: '${liked.length} 首'),
            for (var i = 0; i < liked.length && i < 8; i++)
              TrackRow(
                track: liked[i],
                onTap: () {
                  player.playTrack(liked[i], context: liked);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => const PlayerScreen(),
                    ),
                  );
                },
                trailing: Icon(Icons.favorite_rounded,
                    size: 18, color: spec.accent),
              ),
          ],

          // 空状态引导
          if (recent.isEmpty && liked.isEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: _QuickStart(spec: spec),
            ),
          ],

          const SizedBox(height: 150),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Tok.rPanel),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              spec.accent.withValues(alpha: 0.95),
              spec.accent2.withValues(alpha: 0.65),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '专属精选',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '发现你的下一首歌',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '搜索歌手或歌名，立即播放',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverCard extends StatelessWidget {
  const _CoverCard({required this.track, required this.onTap});
  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 130,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverImage(track: track, size: 130, radius: Tok.rCover),
            const SizedBox(height: 8),
            Text(
              track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              track.artists,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStart extends StatelessWidget {
  const _QuickStart({required this.spec});
  final SkinSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: spec.surface,
        borderRadius: BorderRadius.circular(Tok.rPanel),
        border: Border.all(color: spec.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.headphones_rounded, color: spec.accent, size: 24),
          const SizedBox(height: 12),
          Text('还没有播放记录', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
            '去「探索」搜索一首歌，播放后会自动出现在这里。',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
