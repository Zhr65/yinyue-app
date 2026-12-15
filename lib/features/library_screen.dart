/// 资料库页（TuneFree 4.3.9）：网格封面卡，展示最近播放和收藏。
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
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final library = context.watch<LibraryController>();
    final api = context.read<MusicApi>();

    final recent = library.recent;
    final liked = library.liked;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageTitle(
            '资料库',
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => const SettingsSheet(),
                  ),
                );
              },
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.settings_outlined, size: 22, color: spec.text),
              ),
            ),
          ),
        ),

        // 两张固定卡：我喜欢的、最近播放
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: Tok.cardGap,
              mainAxisSpacing: Tok.cardGap,
              childAspectRatio: 1.05,
            ),
            delegate: SliverChildListDelegate([
              _PlaylistCard(
                title: '我喜欢的音乐',
                subtitle: '${liked.length} 首',
                icon: Icons.favorite_rounded,
                variant: 0,
                onTap: () => _openTracks(context, liked, '我喜欢的音乐'),
              ),
              _PlaylistCard(
                title: '最近播放',
                subtitle: '${recent.length} 首',
                icon: Icons.history_rounded,
                variant: 1,
                onTap: () => _openTracks(context, recent, '最近播放'),
              ),
            ]),
          ),
        ),

        // 最近播放的封面网格
        if (recent.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  Tok.sPage, Tok.sSection, Tok.sPage, Tok.titleToContent),
              child: Text('最近添加', style: theme.textTheme.titleLarge),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: Tok.cardGap,
                mainAxisSpacing: Tok.sGroup,
                childAspectRatio: 0.78,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final t = recent[i];
                  return _TrackCoverTile(
                    track: t,
                    url: api.coverUrl(t.coverURL),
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
        ] else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: Tok.sSection),
              child: EmptyState(
                icon: Icons.library_music_outlined,
                title: '暂无音乐',
                subtitle: '搜索一首歌开始播放吧',
              ),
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

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.variant,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final int variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Tok.rCard),
            child: AspectRatio(
              aspectRatio: 1,
              child: BrandArtwork(variant: variant),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _TrackCoverTile extends StatelessWidget {
  const _TrackCoverTile({
    required this.track,
    required this.url,
    required this.onTap,
  });

  final Track track;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverArt(url: url, radius: Tok.rCard, iconSize: 36),
          const SizedBox(height: 8),
          Text(
            track.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 2),
          Text(
            track.artists,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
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

    return Scaffold(
      backgroundColor: spec.bg,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: tracks.isEmpty
          ? const EmptyState(icon: Icons.music_note, title: '暂无歌曲')
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Tok.rCard),
                          child: SizedBox(
                            width: 110,
                            height: 110,
                            child: BrandArtwork(variant: 0, radius: 0),
                          ),
                        ),
                        const SizedBox(width: Tok.sGroup),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text('${tracks.length} 首歌曲',
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () {
                                  player.playAll(tracks);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      fullscreenDialog: true,
                                      builder: (_) => const PlayerScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('播放全部'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                    child: SizedBox(height: Tok.sLargeSection)),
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
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
    );
  }
}
