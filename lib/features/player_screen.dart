/// 播放页 —— 「唱机」布局：唱片从封套右侧滑出 + 方形强调色播放键 + 下划线分栏。
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/player.dart';
import '../core/skin_scope.dart';
import '../core/theme.dart';
import '../shared/widgets.dart';
import 'lyrics_view.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

enum _Panel { artwork, lyrics, queue }

class _PlayerScreenState extends State<PlayerScreen> {
  _Panel _panel = _Panel.artwork;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.current;
    final spec = SkinScope.of(context);

    if (track == null) {
      return Scaffold(
        backgroundColor: spec.bg,
        body: Center(
          child: Text('未在播放', style: TextStyle(color: spec.muted)),
        ),
      );
    }

    final api = context.read<MusicApi>();
    final cover = api.coverUrl(track.coverURL);
    final lyrics = player.lyricsRaw == null
        ? <LyricLine>[]
        : parseLrc(player.lyricsRaw!);

    return Scaffold(
      backgroundColor: spec.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _Backdrop(colors: player.colors),
          SafeArea(
            child: Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.02),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _buildPanel(cover, lyrics, player, spec),
                  ),
                ),
                _BottomArea(
                  player: player,
                  panel: _panel,
                  onPanel: (p) => setState(() => _panel = p),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(String cover, List<LyricLine> lyrics,
      PlayerService player, SkinSpec spec) {
    switch (_panel) {
      case _Panel.lyrics:
        return Padding(
          key: const ValueKey('lyrics'),
          padding: const EdgeInsets.symmetric(horizontal: Tok.sPlayer),
          child: LyricsView(
            lines: lyrics,
            positionStream: player.positionStream,
            textColor: spec.text,
            accentColor: spec.accent,
            onSeek: player.seek,
          ),
        );
      case _Panel.queue:
        return _QueuePanel(key: const ValueKey('queue'), player: player);
      case _Panel.artwork:
        return _ArtworkPanel(
          key: const ValueKey('artwork'),
          cover: cover,
          name: player.current!.name,
          artist: player.current!.artists,
          sourceName: player.current!.sourceName,
          liked: player.liked,
          onLike: player.toggleLike,
          spec: spec,
        );
    }
  }
}

/// 背景：墨色 + 细点阵 + 当前封面主色柔光（不使用整张封面模糊）。
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.colors});
  final ArtworkColors colors;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final base = Color.lerp(colors.secondary, spec.bg, 0.88) ?? spec.bg;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          color: base,
        ),
        Positioned(
          left: -160,
          top: -180,
          child: Container(
            width: 460,
            height: 460,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  colors.primary.withValues(alpha: 0.22),
                  colors.primary.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: -180,
          bottom: -160,
          child: Container(
            width: 420,
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  spec.accent.withValues(alpha: 0.08),
                  spec.accent.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _PlayGridPainter(
              color: spec.text.withValues(alpha: spec.dark ? 0.045 : 0.06),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayGridPainter extends CustomPainter {
  const _PlayGridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 30.0;
    for (var y = 16.0; y < size.height; y += step) {
      for (var x = 16.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PlayGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            IconButton(
              splashRadius: 22,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Center(
                child: MonoLabel(
                  'NOW PLAYING',
                  color: spec.muted,
                  size: 10.5,
                  letterSpacing: 2.0,
                ),
              ),
            ),
            IconButton(
              splashRadius: 22,
              icon: const Icon(Icons.more_horiz_rounded, size: 23),
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtworkPanel extends StatelessWidget {
  const _ArtworkPanel({
    super.key,
    required this.cover,
    required this.name,
    required this.artist,
    required this.sourceName,
    required this.liked,
    required this.onLike,
    required this.spec,
  });

  final String cover;
  final String name;
  final String artist;
  final String sourceName;
  final bool liked;
  final VoidCallback onLike;
  final SkinSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, 346.0);
        final coverSize = width * 0.76;
        final vinylSize = width * 0.62;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Tok.sPlayer, 2, Tok.sPlayer, 10),
          child: Column(
            children: [
              SizedBox(
                width: width,
                height: coverSize + 16,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 唱盘
                    Positioned(
                      right: 0,
                      top: 16,
                      child: CustomPaint(
                        size: Size.square(vinylSize),
                        painter: _PlayVinylPainter(accent: spec.accent),
                      ),
                    ),
                    // 封套
                    Positioned(
                      left: 0,
                      top: 0,
                      child: Container(
                        width: coverSize,
                        height: coverSize,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Tok.rCover),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.50),
                              blurRadius: 34,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        child: CoverArt(
                          url: cover,
                          radius: Tok.rCover,
                          iconSize: 50,
                          dynamicEffect: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoLabel(
                          'TRACK / ${sourceName.toUpperCase()}',
                          color: spec.accent,
                          size: 9.5,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 26,
                            height: 1.12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          artist.isEmpty ? '未知歌手' : artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLike,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: spec.surface,
                        borderRadius: BorderRadius.circular(Tok.rSmall),
                        border: Border.all(color: spec.border, width: 0.7),
                      ),
                      child: Icon(
                        liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: liked ? spec.accent : spec.text,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlayVinylPainter extends CustomPainter {
  const _PlayVinylPainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0C0F13));
    for (var i = 0; i < 10; i++) {
      canvas.drawCircle(
        center,
        radius * (0.95 - i * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.07),
      );
    }
    canvas.drawCircle(
      center,
      radius * 0.27,
      Paint()..color = accent.withValues(alpha: 0.85),
    );
    canvas.drawCircle(center, radius * 0.055, Paint()..color = Colors.black87);
  }

  @override
  bool shouldRepaint(covariant _PlayVinylPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _QueuePanel extends StatelessWidget {
  const _QueuePanel({super.key, required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = SkinScope.of(context);
    final queue = player.queue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Tok.sPlayer, 8, Tok.sPlayer, 10),
          child: Row(
            children: [
              MonoLabel('QUEUE', color: spec.accent, size: 10),
              const SizedBox(width: 9),
              Text('播放队列', style: theme.textTheme.titleMedium),
              const SizedBox(width: 8),
              Text(
                '${queue.length} 首',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(Tok.sPlayer, 0, Tok.sPlayer, 16),
            itemCount: queue.length,
            itemBuilder: (context, i) {
              final t = queue[i];
              final active = i == player.queueIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => player.playTrack(t, context: player.queue),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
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
                        width: 30,
                        child: Text(
                          '${i + 1}'.padLeft(2, '0'),
                          style: AppTheme.mono(
                            spec,
                            size: 10.5,
                            color: active ? spec.accent : spec.muted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 38,
                        height: 38,
                        child: TrackCover(
                          track: t,
                          radius: Tok.rSmall,
                          iconSize: 15,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: active ? spec.accent : spec.text,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.artists,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      if (active)
                        Icon(Icons.graphic_eq_rounded,
                            size: 16, color: spec.accent),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BottomArea extends StatelessWidget {
  const _BottomArea({
    required this.player,
    required this.panel,
    required this.onPanel,
  });

  final PlayerService player;
  final _Panel panel;
  final ValueChanged<_Panel> onPanel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tok.sPlayer, 0, Tok.sPlayer, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Scrubber(player: player),
          const SizedBox(height: 2),
          _Transport(player: player),
          const SizedBox(height: 10),
          _PanelTabs(panel: panel, onChanged: onPanel),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _Scrubber extends StatefulWidget {
  const _Scrubber({required this.player});
  final PlayerService player;

  @override
  State<_Scrubber> createState() => _ScrubberState();
}

class _ScrubberState extends State<_Scrubber> {
  bool _dragging = false;
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final p = widget.player;
    return StreamBuilder<Duration>(
      stream: p.durationStream,
      builder: (context, durSnap) {
        final total = durSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: p.positionStream,
          builder: (context, posSnap) {
            final pos = posSnap.data ?? Duration.zero;
            final live = total.inMilliseconds > 0
                ? (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
                : 0.0;
            final fraction = _dragging ? (_dragValue ?? live) : live;
            final shown = total.inMilliseconds > 0 && _dragging
                ? Duration(
                    milliseconds: (total.inMilliseconds * fraction).round())
                : pos;

            return Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: spec.accent,
                    inactiveTrackColor: spec.text.withValues(alpha: 0.16),
                    thumbColor: spec.accent,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                    overlayColor: spec.accent.withValues(alpha: 0.12),
                  ),
                  child: Slider(
                    value: fraction,
                    onChanged: total.inMilliseconds > 0
                        ? (v) => setState(() {
                              _dragging = true;
                              _dragValue = v;
                            })
                        : null,
                    onChangeEnd: total.inMilliseconds > 0
                        ? (v) {
                            p.seek(Duration(
                              milliseconds:
                                  (total.inMilliseconds * v).round(),
                            ));
                            setState(() {
                              _dragging = false;
                              _dragValue = null;
                            });
                          }
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    children: [
                      Text(_fmt(shown), style: _timeStyle(spec)),
                      const Spacer(),
                      Text(
                        _fmt(total > shown ? total - shown : Duration.zero),
                        style: _timeStyle(spec),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  TextStyle _timeStyle(SkinSpec spec) => AppTheme.mono(
        spec,
        size: 10.5,
        color: spec.muted,
        letterSpacing: 0.4,
        weight: FontWeight.w500,
      );

  static String _fmt(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final accent = spec.accent;
    final muted = spec.muted;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _IconBtn(
          icon: Icons.shuffle_rounded,
          color: player.shuffleEnabled ? accent : muted,
          size: 20,
          onTap: player.toggleShuffle,
        ),
        _IconBtn(
          icon: Icons.skip_previous_rounded,
          color: spec.text,
          size: 32,
          onTap: player.previous,
          padding: 4,
        ),
        _PlayPause(player: player),
        _IconBtn(
          icon: Icons.skip_next_rounded,
          color: spec.text,
          size: 32,
          onTap: player.next,
          padding: 4,
        ),
        _IconBtn(
          icon: player.repeatMode == 2
              ? Icons.repeat_one_rounded
              : Icons.repeat_rounded,
          color: player.repeatMode != 0 ? accent : muted,
          size: 20,
          onTap: player.cycleRepeatMode,
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.icon,
    required this.color,
    required this.size,
    required this.onTap,
    this.padding = 8,
  });
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onTap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

class _PlayPause extends StatelessWidget {
  const _PlayPause({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: player.togglePlay,
      child: Container(
        width: Tok.playButton,
        height: Tok.playButton,
        decoration: BoxDecoration(
          color: spec.accent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: spec.accent.withValues(alpha: 0.22),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: player.loading
            ? Padding(
                padding: const EdgeInsets.all(22),
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: spec.onAccent,
                ),
              )
            : StreamBuilder(
                stream: player.stateStream,
                builder: (context, snap) {
                  final playing = snap.data?.playing ?? false;
                  return Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 38,
                    color: spec.onAccent,
                  );
                },
              ),
      ),
    );
  }
}

class _PanelTabs extends StatelessWidget {
  const _PanelTabs({required this.panel, required this.onChanged});

  final _Panel panel;
  final ValueChanged<_Panel> onChanged;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    final items = <(_Panel, String, String)>[
      (_Panel.artwork, '01', '封面'),
      (_Panel.lyrics, '02', '歌词'),
      (_Panel.queue, '03', '队列'),
    ];
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(item.$1),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.$2,
                          style: AppTheme.mono(
                            spec,
                            size: 9,
                            color: panel == item.$1
                                ? spec.accent
                                : spec.muted.withValues(alpha: 0.7),
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          item.$3,
                          style: TextStyle(
                            color: panel == item.$1 ? spec.text : spec.muted,
                            fontSize: 12,
                            fontWeight: panel == item.$1
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 2,
                    color: panel == item.$1
                        ? spec.accent
                        : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
