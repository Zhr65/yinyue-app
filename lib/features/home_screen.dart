/// 推荐页，对齐 Coda AggregateHomeView / HomeView：
///
///   AppTabRootTitleHeader「推荐」（34pt bold）
///   「专属精选推荐」：250×334 大卡横向架（22 圆角，大标题字）
///   每个分区：22pt semibold 标题 + 横向内容
///     - 歌曲架：每列 3 行，行高 56，封面 44，列宽 屏宽-28
///     - 封面架：178×178 方图 + 两行标题 + 一行副标题，22 圆角
/// 分区节奏 32pt。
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenSearch});

  final VoidCallback? onOpenSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 推荐内容：用热门关键词搜到的歌单式歌曲，按分区展示。
  final List<_Feed> _feeds = [];

  bool _loading = true;
  bool _started = false;

  static const _seedQueries = <String, List<String>>{
    '华语流行': ['周杰伦', '林俊杰'],
    '经典回忆': ['晴天', '陈奕迅'],
    '新生代': ['邓紫棋', '薛之谦'],
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final api = context.read<MusicApi>();

    // 并行搜索，避免串行等待（每个关键词 5-20 秒）
    final futures = <Future<_Feed?>>[];
    for (final entry in _seedQueries.entries) {
      futures.add(() async {
        final tracks = <Track>[];
        for (final q in entry.value) {
          try {
            final list = await api.search(q, limit: 3);
            for (final t in list) {
              if (!tracks.any((e) => e.id == t.id)) tracks.add(t);
            }
          } catch (_) {}
        }
        if (tracks.isEmpty) return null;
        return _Feed(title: entry.key, tracks: tracks.take(6).toList());
      }());
    }

    final results = (await Future.wait(futures)).whereType<_Feed>().toList();
    if (!mounted) return;
    setState(() {
      _feeds
        ..clear()
        ..addAll(results);
      _loading = false;
    });
  }

  void _play(Track track, List<Track> queue) {
    final player = context.read<PlayerService>();
    player.playTrack(track, context: queue);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PlayerScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final library = context.watch<LibraryController>();

    return Container(
      color: spec.bg,
      child: RefreshIndicator(
        onRefresh: _load,
        color: spec.accent,
        backgroundColor: spec.surface,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: PageTitle('推荐')),
            if (_loading)
              const SliverToBoxAdapter(child: _HomeSkeleton())
            else ...[
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          Tok.sPage, 8, Tok.sPage, 12),
                      child: Text(
                        '专属精选推荐',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _FeaturedRow(
                      onTap: () => widget.onOpenSearch?.call(),
                    ),
                  ],
                ),
              ),
              if (library.recent.isNotEmpty)
                SliverToBoxAdapter(
                  child: _Section(
                    title: '最近播放',
                    onMore: widget.onOpenSearch,
                    child: _RecentShelf(
                      tracks: library.recent.take(10).toList(),
                      onTap: (t) => _play(t, library.recent),
                    ),
                  ),
                ),
              if (library.liked.isNotEmpty)
                SliverToBoxAdapter(
                  child: _Section(
                    title: '我喜欢的音乐',
                    subtitle: '${library.liked.length}',
                    child: SongShelf(
                      tracks: library.liked.take(9).toList(),
                      onTapTrack: (t) => _play(t, library.liked),
                    ),
                  ),
                ),
              for (var i = 0; i < _feeds.length; i++)
                SliverToBoxAdapter(
                  child: _Section(
                    title: _feeds[i].title,
                    onMore: widget.onOpenSearch,
                    child: SongShelf(
                      tracks: _feeds[i].tracks,
                      onTapTrack: (t) => _play(t, _feeds[i].tracks),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 160)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Feed {
  final String title;
  final List<Track> tracks;
  _Feed({required this.title, required this.tracks});
}

/// 分区：标题 + 内容，节奏 32。
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.subtitle,
    this.onMore,
  });

  final String title;
  final Widget child;
  final String? subtitle;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Tok.sDiscovery),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: title, subtitle: subtitle, onAction: onMore),
          const SizedBox(height: Tok.sComponent),
          child,
        ],
      ),
    );
  }
}

/// 「专属精选推荐」：250×334 大卡，22 圆角，底部渐变压暗 + 文字。
/// 对应 Coda FeaturedCard（caption 13 / headline 44 居中 / detail 14）。
class _FeaturedRow extends StatelessWidget {
  const _FeaturedRow({required this.onTap});
  final VoidCallback onTap;

  static const _cards = [
    (headline: '华语', caption: '专属精选推荐', detail: '周杰伦、林俊杰、陈奕迅\n经典与流行一次听够', seed: 0),
    (headline: '晴天', caption: '编辑精选', detail: '把耳机音量调大一点\n让旋律替你说话', seed: 1),
    (headline: '夜晚', caption: '此刻适合', detail: '适合夜晚的十首歌\n慢下来，听一会儿', seed: 2),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tok.featuredHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
        itemCount: _cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.sControl),
        itemBuilder: (context, i) {
          final c = _cards[i];
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: Tok.featuredWidth,
              height: Tok.featuredHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Tok.rCover),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverArtwork(headline: c.headline, seed: c.seed),
                    // 底部渐变压暗，保证文字可读（clear 0.55 → black 0.42）
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0x6B000000)],
                          stops: [0.55, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            c.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.detail,
                            maxLines: 3,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 最近播放：178 方图封面架，22 圆角。
class _RecentShelf extends StatelessWidget {
  const _RecentShelf({required this.tracks, required this.onTap});
  final List<Track> tracks;
  final ValueChanged<Track> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tok.cardSize + 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.sComponent),
        itemBuilder: (context, i) {
          final t = tracks[i];
          return CoverCardBody(
            title: t.name,
            subtitle: t.artists,
            url: context.read<MusicApi>().coverUrl(t.coverURL),
            seed: t.id,
            onTap: () => onTap(t),
          );
        },
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 140, height: 26, radius: 6),
          const SizedBox(height: 12),
          const Skeleton(width: 250, height: 334, radius: Tok.rCover),
          const SizedBox(height: Tok.sDiscovery),
          const Skeleton(width: 120, height: 22, radius: 6),
          const SizedBox(height: 12),
          for (var i = 0; i < 3; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Skeleton(width: 44, height: 44, radius: 6),
                  SizedBox(width: 12),
                  Expanded(child: Skeleton(height: 36, radius: 6)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
