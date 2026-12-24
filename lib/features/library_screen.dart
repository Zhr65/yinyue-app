/// 资料库页 —— 唱片账本：左侧书脊条、等宽计数、收纳盒式封面网格。
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/library.dart';
import '../core/models.dart';
import '../core/player.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';
import 'player_screen.dart';
import 'profile_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final recent = library.recent;
    final liked = library.liked;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageTitle(
            '资料库',
            overline: 'LIBRARY / 02',
            subtitle: '本地收藏与最近播放',
            trailing: CircleIconButton(
              icon: Icons.settings_outlined,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => const SettingsSheet(),
                  ),
                );
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Row(
              children: [
                Expanded(
                  child: _SleeveStat(
                    code: 'LIKED',
                    title: '我喜欢的音乐',
                    count: liked.length,
                    icon: Icons.favorite_rounded,
                    filled: true,
                    onTap: () =>
                        _openTracks(context, liked, '我喜欢的音乐'),
                  ),
                ),
                const SizedBox(width: Tok.cardGap),
                Expanded(
                  child: _SleeveStat(
                    code: 'RECENT',
                    title: '最近播放',
                    count: recent.length,
                    icon: Icons.history_rounded,
                    filled: false,
                    onTap: () => _openTracks(context, recent, '最近播放'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (recent.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
          SliverToBoxAdapter(
            child: SectionHeader(
              title: '最近播放',
              number: '01',
              action: '播放全部',
              onAction: () {
                final player = context.read<PlayerService>();
                player.playAll(recent);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => const PlayerScreen(),
                  ),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: Tok.titleToContent)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: Tok.cardGap,
                mainAxisSpacing: 22,
                childAspectRatio: 0.78,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final t = recent[i];
                  return _SleeveTile(
                    track: t,
                    number: '${i + 1}'.padLeft(2, '0'),
                    onTap: () {
                      final player = context.read<PlayerService>();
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
                childCount: recent.length > 8 ? 8 : recent.length,
              ),
            ),
          ),
        ],
        if (recent.isEmpty)
          const SliverToBoxAdapter(
            child: SizedBox(height: 90),
          ),
        if (recent.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.inventory_2_outlined,
              title: '收纳盒还是空的',
              subtitle: '在搜索页找到喜欢的歌，播放后会自动收进这里',
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 180)),
      ],
    );
  }

  void _openTracks(BuildContext context, List<Track> tracks, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _TrackListPage(title: title, tracks: tracks),
      ),
    );
  }
}

/// 唱片账本卡片：左侧书脊条 + 等宽代码 + 大号计数。
class _SleeveStat extends StatelessWidget {
  const _SleeveStat({
    required this.code,
    required this.title,
    required this.count,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String code;
  final String title;
  final int count;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final fg = filled ? spec.onAccent : spec.text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 118,
        decoration: BoxDecoration(
          color: filled ? spec.accent : spec.surface,
          borderRadius: BorderRadius.circular(Tok.rCard),
          border:
              filled ? null : Border.all(color: spec.border, width: 0.7),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Tok.rCard),
          child: Row(
            children: [
              Container(
                width: 5,
                color: filled
                    ? spec.onAccent.withValues(alpha: 0.85)
                    : spec.accent,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              code,
                              style: AppTheme.mono(
                                spec,
                                size: 9.5,
                                color: fg.withValues(alpha: 0.68),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          Icon(icon, size: 16, color: fg.withValues(alpha: 0.82)),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        '$count',
                        style: TextStyle(
                          color: fg,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.86),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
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

class _SleeveTile extends StatelessWidget {
  const _SleeveTile({
    required this.track,
    required this.number,
    required this.onTap,
  });
  final Track track;
  final String number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final api = context.read<MusicApi>();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CoverArt(
                    url: api.coverUrl(track.coverURL),
                    radius: Tok.rStandard,
                    iconSize: 30,
                  ),
                ),
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.66),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      number,
                      style: AppTheme.mono(spec,
                          size: 9,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            track.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            track.artists,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

/// 歌单内页。
class _TrackListPage extends StatelessWidget {
  const _TrackListPage({required this.title, required this.tracks});
  final String title;
  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final player = context.read<PlayerService>();
    final cover = tracks.isEmpty
        ? ''
        : context.read<MusicApi>().coverUrl(tracks.first.coverURL);

    return Scaffold(
      backgroundColor: spec.bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: spec.bg.withValues(alpha: 0.94),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 22),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(title, style: theme.textTheme.titleMedium),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  Tok.sPage, 8, Tok.sPage, Tok.sGroup),
              child: Row(
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Tok.rStandard),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.30),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: CoverArt(
                      url: cover,
                      radius: Tok.rStandard,
                      iconSize: 40,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoLabel('PLAYLIST', color: spec.accent, size: 9.5),
                        const SizedBox(height: 6),
                        Text(title, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 5),
                        Text(
                          '${tracks.length} 首歌曲',
                          style: AppTheme.mono(spec, size: 10.5),
                        ),
                        const SizedBox(height: 14),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            player.playAll(tracks);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                fullscreenDialog: true,
                                builder: (_) => const PlayerScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: spec.accent,
                              borderRadius: BorderRadius.circular(Tok.rSmall),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.play_arrow_rounded,
                                    color: spec.onAccent, size: 19),
                                const SizedBox(width: 4),
                                Text(
                                  '播放全部',
                                  style: TextStyle(
                                    color: spec.onAccent,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tracks.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.music_note_rounded,
                title: '暂无歌曲',
              ),
            )
          else
            SliverList.builder(
              itemCount: tracks.length,
              itemBuilder: (context, i) => SongRow(
                track: tracks[i],
                index: i,
                onTap: () {
                  player.playTrack(tracks[i], context: tracks);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => const PlayerScreen(),
                    ),
                  );
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 60)),
        ],
      ),
    );
  }
}
