/// 音乐库页，对齐 Coda LibraryView：
///   大标题「音乐库」，右上角设置齿轮
///   账号头部：左侧头像（100 高），右侧平台名 + 昵称 + 4 个圆形快捷入口
///   下方：两列封面卡片网格（178 方图，22 圆角，两行标题 + 一行副标题）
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
import 'settings_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final library = context.watch<LibraryController>();

    final recent = library.recent;
    final liked = library.liked;

    return Container(
      color: spec.bg,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: PageTitle(
              '音乐库',
              trailing: _RoundIconButton(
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

          // 账号头部
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  Tok.sPage, Tok.sComponent, Tok.sPage, 0),
              child: SizedBox(
                height: 100,
                child: Row(
                  children: [
                    // 头像堆叠
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            child: _Avatar(
                              color: const Color(0xFFEC4949),
                              icon: Icons.music_note_rounded,
                              size: 100,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: _Avatar(
                              color: const Color(0xFF1DB954),
                              icon: Icons.queue_music_rounded,
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Tok.sComponent),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ProviderMark(size: 16),
                              const SizedBox(width: 6),
                              Text(
                                '内置音源',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: spec.muted,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            '音乐空间',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: spec.text,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              _ShortcutCircle(
                                icon: Icons.schedule_rounded,
                                label: '最近',
                                onTap: () {},
                              ),
                              const Spacer(),
                              _ShortcutCircle(
                                icon: Icons.favorite_border_rounded,
                                label: '喜欢',
                                onTap: () {},
                              ),
                              const Spacer(),
                              _ShortcutCircle(
                                icon: Icons.cloud_download_outlined,
                                label: '下载',
                                onTap: () {},
                              ),
                              const Spacer(),
                              _ShortcutCircle(
                                icon: Icons.more_horiz_rounded,
                                label: '更多',
                                onTap: () {},
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),

          // 两列封面卡片网格
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: Tok.sComponent,
                mainAxisSpacing: Tok.sGroup,
                childAspectRatio: 0.66,
              ),
              delegate: SliverChildListDelegate([
                _LibraryPlaylistCard(
                  title: '我喜欢的音乐',
                  subtitle: '${liked.length} 首歌曲',
                  icon: Icons.favorite_rounded,
                  color: const Color(0xFFEC4949),
                  onTap: () => _openTracks(context, liked, '我喜欢的音乐'),
                ),
                _LibraryPlaylistCard(
                  title: '最近播放',
                  subtitle: '${recent.length} 首歌曲',
                  icon: Icons.history_rounded,
                  color: const Color(0xFF3A6BFF),
                  onTap: () => _openTracks(context, recent, '最近播放'),
                ),
              ]),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 160)),
        ],
      ),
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.color, required this.icon, required this.size});
  final Color color;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(
          color: SkinScope.of(context).bg,
          width: size > 60 ? 3 : 2,
        ),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.45),
    );
  }
}

class _ShortcutCircle extends StatelessWidget {
  const _ShortcutCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: spec.text.withValues(alpha: 0.08),
            border: Border.all(
              color: spec.text.withValues(alpha: 0.10),
              width: 0.6,
            ),
          ),
          child: Icon(icon, size: 20, color: spec.text),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 22, color: spec.text),
      ),
    );
  }
}

class _LibraryPlaylistCard extends StatelessWidget {
  const _LibraryPlaylistCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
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
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Tok.rCover),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color,
                      Color.lerp(color, Colors.black, 0.55)!,
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(icon, size: 56, color: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: Tok.sSmall),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge
                ?.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// 歌单内页：封面 + 标题 + 播放全部 + 歌曲列表。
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
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              colors: [
                                spec.accent,
                                Color.lerp(spec.accent, Colors.black, 0.5)!,
                              ],
                            ),
                          ),
                          child: const Icon(Icons.music_note_rounded,
                              size: 48, color: Colors.white),
                        ),
                        const SizedBox(width: Tok.sGroup),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: theme.textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text('${tracks.length} 首歌曲',
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: 16),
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
