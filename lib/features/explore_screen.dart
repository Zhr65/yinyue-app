/// 探索页 —— 「声场 / Sonic Crate」原创首页。
///
/// 结构：现在播放舞台（唱片 + 波形）→ 唱片收纳盒（倾斜封面）→ 编辑精选列表。
library;

import 'dart:math' as math;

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
    for (final q in ['周杰伦', '林俊杰']) {
      try {
        final list = await api.search(q, limit: 12);
        for (final t in list) {
          if (!all.any((e) => e.key == t.key)) all.add(t);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _daily = all.take(10).toList();
      _loading = false;
    });
  }

  void _openPlayer(Track track, List<Track> queue) {
    final player = context.read<PlayerService>();
    player.playTrack(track, context: queue);
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const PlayerScreen(),
      ),
    );
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 6) return '夜深了';
    if (h < 12) return '早上好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final library = context.watch<LibraryController>();
    final player = context.watch<PlayerService>();
    final recent = library.recent;
    final stageTrack = player.current ??
        (recent.isNotEmpty ? recent.first : (_daily.isNotEmpty ? _daily.first : null));
    final stageList = player.current != null
        ? player.queue
        : (recent.isNotEmpty ? recent : _daily);

    return RefreshIndicator(
      onRefresh: _load,
      color: spec.accent,
      backgroundColor: spec.elevated,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: PageTitle(
              '探索',
              overline: 'DISCOVER / 01',
              subtitle: '$_greeting · 今天听点什么',
              trailing: CircleIconButton(
                icon: Icons.search_rounded,
                onTap: widget.onOpenSearch ?? () {},
              ),
            ),
          ),

          // 现在播放舞台
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
              child: _loading
                  ? const Skeleton(height: 198)
                  : _NowStage(
                      track: stageTrack,
                      playing: player.playing && player.current != null,
                      onPlay: () {
                        if (player.current != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              fullscreenDialog: true,
                              builder: (_) => const PlayerScreen(),
                            ),
                          );
                        } else if (stageTrack != null) {
                          _openPlayer(stageTrack, stageList);
                        } else {
                          widget.onOpenSearch?.call();
                        }
                      },
                    ),
            ),
          ),

          // 唱片收纳盒
          const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
          const SliverToBoxAdapter(
            child: SectionHeader(title: '最近播放', number: '01'),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: Tok.titleToContent)),
          SliverToBoxAdapter(
            child: _loading
                ? const _ShelfSkeleton()
                : recent.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Tok.sPage),
                        child: _CrateEmpty(
                          label: 'EMPTY CRATE',
                          text: '还没有播放记录',
                          onTap: widget.onOpenSearch,
                        ),
                      )
                    : _CrateShelf(
                        tracks: recent.take(12).toList(),
                        onTap: (t) => _openPlayer(t, recent),
                      ),
          ),

          // 编辑精选
          const SliverToBoxAdapter(child: SizedBox(height: Tok.sSection)),
          SliverToBoxAdapter(
            child: SectionHeader(
              title: '为你推荐',
              number: '02',
              action: _daily.isEmpty ? null : '播放全部',
              onAction: _daily.isEmpty
                  ? null
                  : () {
                      final player = context.read<PlayerService>();
                      player.playAll(_daily);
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
          if (_loading)
            SliverList.builder(
              itemCount: 4,
              itemBuilder: (_, __) => const Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: Tok.sPage, vertical: 8),
                child: Row(
                  children: [
                    Skeleton(width: 42, height: 42, radius: Tok.rSmall),
                    SizedBox(width: 12),
                    Expanded(child: Skeleton(height: 32, radius: 6)),
                  ],
                ),
              ),
            )
          else if (_daily.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
                child: _CrateEmpty(
                  label: 'NO SIGNAL',
                  text: '搜索一首你喜欢的歌',
                  onTap: widget.onOpenSearch,
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: _daily.length,
              itemBuilder: (context, i) => _PickRow(
                index: i,
                track: _daily[i],
                onTap: () => _openPlayer(_daily[i], _daily),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 180)),
        ],
      ),
    );
  }
}

/// 现在播放舞台：唱片滑出封套 + 波形 + 主操作。
class _NowStage extends StatelessWidget {
  const _NowStage({
    required this.track,
    required this.playing,
    required this.onPlay,
  });

  final Track? track;
  final bool playing;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final api = context.read<MusicApi>();
    final cover = track == null ? '' : api.coverUrl(track!.coverURL);

    return Container(
      height: 198,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: spec.surface,
        borderRadius: BorderRadius.circular(Tok.rCard),
        border: Border.all(color: spec.border, width: 0.7),
      ),
      child: Row(
        children: [
          // 唱片 + 封套
          SizedBox(
            width: 142,
            height: 168,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -2,
                  top: 18,
                  child: CustomPaint(
                    size: const Size(124, 124),
                    painter: _VinylPainter(accent: spec.accent),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 8,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Tok.rStandard),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: CoverArt(
                      url: cover,
                      radius: Tok.rStandard,
                      iconSize: 34,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MonoLabel(
                      track == null ? 'READY' : 'NOW PLAYING',
                      color: spec.accent,
                      size: 10,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(height: 1, color: spec.border),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  track?.name ?? '从一首歌开始',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 19,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  track == null
                      ? '搜索或登录平台，声场为你展开'
                      : (track!.artists.isEmpty ? '未知歌手' : track!.artists),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                SizedBox(
                  height: 26,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _WavePainter(
                      active: track != null,
                      color: spec.accent,
                      dim: spec.muted.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onPlay,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: spec.accent,
                          borderRadius: BorderRadius.circular(Tok.rSmall + 2),
                        ),
                        child: Icon(
                          track == null
                              ? Icons.search_rounded
                              : (playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded),
                          size: 23,
                          color: spec.onAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      track == null ? '去搜索' : (playing ? '正在播放' : '播放'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: spec.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    if (track != null)
                      MonoLabel(
                        track!.sourceName.toUpperCase(),
                        size: 8.5,
                        letterSpacing: 0.6,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  const _VinylPainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0B0D10));
    for (var i = 0; i < 8; i++) {
      final r = radius * (0.94 - i * 0.075);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.07),
      );
    }
    canvas.drawCircle(
      center,
      radius * 0.28,
      Paint()..color = accent.withValues(alpha: 0.85),
    );
    canvas.drawCircle(center, radius * 0.05, Paint()..color = Colors.black87);
  }

  @override
  bool shouldRepaint(covariant _VinylPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.active,
    required this.color,
    required this.dim,
  });
  final bool active;
  final Color color;
  final Color dim;

  @override
  void paint(Canvas canvas, Size size) {
    const heights = [
      0.35, 0.62, 0.45, 0.88, 0.55, 0.74, 0.42, 0.96, 0.60, 0.50,
      0.80, 0.38, 0.68, 0.52, 0.90, 0.46, 0.72, 0.58, 0.34, 0.82,
      0.48, 0.66, 0.40, 0.76,
    ];
    final paint = Paint()
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = active ? color : dim;
    final gap = size.width / (heights.length - 1);
    for (var i = 0; i < heights.length; i++) {
      final x = i * gap;
      final h = size.height * heights[i];
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.active != active || oldDelegate.color != color;
}

class _CrateShelf extends StatelessWidget {
  const _CrateShelf({required this.tracks, required this.onTap});
  final List<Track> tracks;
  final ValueChanged<Track> onTap;

  @override
  Widget build(BuildContext context) {
    final api = context.read<MusicApi>();
    return SizedBox(
      height: Tok.coverShelfItem + 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage, vertical: 4),
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final t = tracks[i];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: CoverCard(
              title: t.name,
              subtitle: t.artists,
              url: api.coverUrl(t.coverURL),
              size: Tok.coverShelfItem,
              number: '${i + 1}'.padLeft(2, '0'),
              angle: i.isEven ? -0.022 : 0.022,
              onTap: () => onTap(t),
            ),
          );
        },
      ),
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({required this.index, required this.track, required this.onTap});
  final int index;
  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    final api = context.read<MusicApi>();
    final duration = track.duration > 0
        ? '${track.duration ~/ 60}:${(track.duration.round() % 60).toString().padLeft(2, '0')}'
        : '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Tok.sPage, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: spec.border.withValues(alpha: 0.55),
                width: 0.6,
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  '${index + 1}'.padLeft(2, '0'),
                  style: AppTheme.mono(
                    spec,
                    size: index < 3 ? 15 : 12,
                    color: index < 3 ? spec.accent : spec.muted,
                    weight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 44,
                height: 44,
                child: CoverArt(
                  url: api.coverUrl(track.coverURL),
                  radius: Tok.rSmall,
                  iconSize: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.artists,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MonoLabel(track.sourceName.toUpperCase(),
                      size: 8.5, letterSpacing: 0.5),
                  if (duration.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      duration,
                      style: AppTheme.mono(spec,
                          size: 10, color: spec.muted, letterSpacing: 0.4),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CrateEmpty extends StatelessWidget {
  const _CrateEmpty({
    required this.label,
    required this.text,
    this.onTap,
  });
  final String label;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 84,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: spec.surface,
          borderRadius: BorderRadius.circular(Tok.rCard),
          border: Border.all(color: spec.border, width: 0.7),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 34,
              decoration: BoxDecoration(
                color: spec.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MonoLabel(label, color: spec.accent, size: 9.5),
                  const SizedBox(height: 4),
                  Text(text, style: theme.textTheme.titleSmall),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: spec.muted),
          ],
        ),
      ),
    );
  }
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tok.coverShelfItem + 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tok.sPage, vertical: 4),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (_, __) => const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: Tok.coverShelfItem, height: Tok.coverShelfItem),
            SizedBox(height: 10),
            Skeleton(width: 96, height: 12, radius: 4),
            SizedBox(height: 6),
            Skeleton(width: 64, height: 10, radius: 4),
          ],
        ),
      ),
    );
  }
}
