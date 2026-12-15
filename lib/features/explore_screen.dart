/// 探索页，按 TuneFree 4.3.9 实测：
///   顶栏：左「红源」按钮 / 中「探索」标题 / 右听歌识曲
///   专属精选：2 张固定品牌渐变大卡（品红/蓝），高 194dp，圆角 12
///   最近播放：186dp 横滑封面卡，圆角 12，卡间距 12
///   此刻想听：连接账号横幅
///   分区间距 28，标题到内容 12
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

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.onOpenSearch});

  final VoidCallback? onOpenSearch;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<Track> _daily = [];
  bool _loading = true;
  bool _started = false;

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
    final all = <Track>[];
    for (final q in ['晴天', '周杰伦']) {
      try {
        final list = await api.search(q, limit: 6);
        for (final t in list) {
          if (!all.any((e) => e.id == t.id)) all.add(t);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _daily = all.take(10).toList();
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

    return CustomScrollView(
      slivers: [
        // 顶栏
        SliverToBoxAdapter(
          child: _TopBar(
            onSearch: widget.onOpenSearch,
          ),
        ),

        // 专属精选
        const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
        SliverToBoxAdapter(
          child: SectionHeader(title: '专属精选', action: '往期', onAction: () {}),
        ),
        const SliverToBoxAdapter(
            child: SizedBox(height: Tok.titleToContent)),
        SliverToBoxAdapter(child: _FeaturedCards(onTap: widget.onOpenSearch)),

        // 最近播放
        const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
        SliverToBoxAdapter(
          child: SectionHeader(title: '最近播放'),
        ),
        const SliverToBoxAdapter(
            child: SizedBox(height: Tok.titleToContent)),
        if (_loading)
          const SliverToBoxAdapter(child: _ShelfSkeleton())
        else if (_daily.isNotEmpty || library.recent.isNotEmpty)
          SliverToBoxAdapter(
            child: _CoverShelf(
              tracks: library.recent.isNotEmpty ? library.recent : _daily,
              onTap: (t) => _play(
                t,
                library.recent.isNotEmpty ? library.recent : _daily,
              ),
            ),
          )
        else
          const SliverToBoxAdapter(child: SizedBox(height: 200)),

        // 此刻想听
        const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
        SliverToBoxAdapter(
          child: SectionHeader(title: '此刻想听'),
        ),
        const SliverToBoxAdapter(
            child: SizedBox(height: Tok.titleToContent)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: GlassBanner(
                title: '连接账号，开始音乐漫游',
                accent: spec.accent,
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 180)),
      ],
    );
  }
}

/// 顶栏：左「红源」胶囊 / 中探索 / 右听歌识曲。
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSearch});
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          Tok.sPage, MediaQuery.of(context).padding.top + 8, Tok.sPage, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: spec.surface,
              borderRadius: BorderRadius.circular(Tok.rPill),
              border: Border.all(color: spec.border, width: 0.5),
            ),
            child: Text(
              '红源',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontSize: 15, color: spec.text),
            ),
          ),
          Expanded(
            child: Text(
              '探索',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onSearch,
            child: Icon(Icons.graphic_eq_rounded, size: 22, color: spec.text),
          ),
        ],
      ),
    );
  }
}

/// 专属精选：2 张固定品牌渐变大卡，高 194，宽约 300。
class _FeaturedCards extends StatelessWidget {
  const _FeaturedCards({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 194,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
        itemCount: 2,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.cardGap),
        itemBuilder: (context, i) {
          final isFirst = i == 0;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Tok.rCard),
              child: SizedBox(
                width: 300,
                height: 194,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BrandArtwork(variant: isFirst ? 0 : 1, radius: 0),
                    // 底部渐变压暗
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0x99000000)],
                          stops: [0.35, 1.0],
                        ),
                      ),
                    ),
                    // 顶部品牌行
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 14,
                      child: Row(
                        children: [
                          const Icon(Icons.graphic_eq,
                              size: 20, color: Colors.white),
                          const SizedBox(width: 6),
                          const Text(
                            'TuneFree',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            isFirst ? '今天 · 周二' : '为你推荐',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 主标题 + 副标题
                    Positioned(
                      left: 16,
                      right: 70,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isFirst ? '每日推荐' : '音乐漫游',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isFirst
                                ? '从周杰伦出发，发现更多喜欢'
                                : '连接账号，开启专属漫游',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 播放按钮 56dp 圆
                    Positioned(
                      right: 16,
                      bottom: 20,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            size: 28, color: Color(0xFF1D1D1F)),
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

/// 最近播放：186dp 横滑封面卡。
class _CoverShelf extends StatelessWidget {
  const _CoverShelf({required this.tracks, required this.onTap});
  final List<Track> tracks;
  final ValueChanged<Track> onTap;

  @override
  Widget build(BuildContext context) {
    final api = context.read<MusicApi>();
    return SizedBox(
      height: Tok.coverShelfItem + 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.cardGap),
        itemBuilder: (context, i) {
          final t = tracks[i];
          return CoverCard(
            title: t.name,
            subtitle: t.artists,
            url: api.coverUrl(t.coverURL),
            variant: t.id,
            onTap: () => onTap(t),
          );
        },
      ),
    );
  }
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tok.coverShelfItem + 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: Tok.cardGap),
        itemBuilder: (_, __) => const Skeleton(
          width: Tok.coverShelfItem,
          height: Tok.coverShelfItem,
        ),
      ),
    );
  }
}

/// 玻璃横幅。
class GlassBanner extends StatelessWidget {
  const GlassBanner({super.key, required this.title, required this.accent});
  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tok.rCard),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.85),
            accent.withValues(alpha: 0.35),
          ],
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 24),
        ],
      ),
    );
  }
}
