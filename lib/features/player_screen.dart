/// 播放页，按 TuneFree 4.3.9 实测规格：
///   顶部收起手柄 34dp
///   大封面 341dp，圆角 10，垂直偏上
///   歌名 28sp bold，歌手 15sp/0.65
///   进度条 3dp + 剩余时间
///   主播放键 80dp 白色圆，上一首/下一首 64dp
///   音量条 + 底部工具行（封面/歌词/队列）
///   背景为封面驱动的流体色。
library;

import 'dart:ui' as ui;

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
          child: Text('未在播放',
              style: TextStyle(color: spec.text.withValues(alpha: 0.5))),
        ),
      );
    }

    final api = context.read<MusicApi>();
    final cover = api.coverUrl(track.coverURL);
    final lyrics = player.lyricsRaw == null
        ? <LyricLine>[]
        : parseLrc(player.lyricsRaw!);

    return Scaffold(
      body: Stack(
        children: [
          // 流体背景
          _FluidBackground(colors: player.colors, cover: cover),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tok.sPlayer),
              child: Column(
                children: [
                  // 收起手柄
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragEnd: (d) {
                      if ((d.primaryVelocity ?? 0) > 150) {
                        Navigator.of(context).maybePop();
                      }
                    },
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      height: 34,
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 内容面板
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: _buildPanel(cover, lyrics, player, spec),
                    ),
                  ),

                  // 底部控制区
                  _Controls(
                    player: player,
                    panel: _panel,
                    onPanel: (p) => setState(() => _panel = p),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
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
        if (lyrics.isEmpty) {
          return Center(
            key: const ValueKey('nolyrics'),
            child: Text(
              '暂无歌词',
              style: TextStyle(color: spec.text.withValues(alpha: 0.5)),
            ),
          );
        }
        return LyricsView(
          key: const ValueKey('lyrics'),
          lines: lyrics,
          positionStream: player.positionStream,
          textColor: spec.text,
          onSeek: player.seek,
        );
      case _Panel.queue:
        return _QueuePanel(key: const ValueKey('queue'), player: player);
      case _Panel.artwork:
        return _ArtworkPanel(
          key: const ValueKey('artwork'),
          cover: cover,
          name: player.current!.name,
          artist: player.current!.artists,
          playing: player.playing,
          liked: player.liked,
          onLike: player.toggleLike,
          spec: spec,
        );
    }
  }
}

/// 流体背景：封面主色大色块 + 模糊封面 + 暗角。
class _FluidBackground extends StatelessWidget {
  const _FluidBackground({required this.colors, required this.cover});
  final ArtworkColors colors;
  final String cover;

  @override
  Widget build(BuildContext context) {
    final base = Color.lerp(colors.secondary, Colors.black, 0.72)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 700),
          color: base,
        ),
        if (cover.isNotEmpty)
          Opacity(
            opacity: 0.4,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 70, sigmaY: 70),
              child: Image.network(
                cover,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        _blob(colors.primary, const Alignment(-0.6, -0.5), 0.5),
        _blob(colors.secondary, const Alignment(0.7, 0.5), 0.4),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Color(0x99000000)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _blob(Color color, Alignment align, double opacity) {
    return Align(
      alignment: align,
      child: FractionallySizedBox(
        widthFactor: 1.2,
        heightFactor: 1.0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 封面面板：大封面 341dp + 歌名 + 歌手 + 收藏。
class _ArtworkPanel extends StatelessWidget {
  const _ArtworkPanel({
    super.key,
    required this.cover,
    required this.name,
    required this.artist,
    required this.playing,
    required this.liked,
    required this.onLike,
    required this.spec,
  });

  final String cover;
  final String name;
  final String artist;
  final bool playing;
  final bool liked;
  final VoidCallback onLike;
  final SkinSpec spec;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.maxWidth.clamp(0.0, Tok.playerCover);
        return SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 8),
              AnimatedScale(
                scale: playing ? 1.0 : 0.95,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Tok.rCover),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 36,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: CoverArt(url: cover, radius: Tok.rCover, iconSize: 56),
                ),
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onLike,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          liked ? Icons.favorite : Icons.favorite_border,
                          size: 24,
                          color: liked ? spec.accent : Colors.white,
                        ),
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.more_horiz, size: 24, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 队列面板。
class _QueuePanel extends StatelessWidget {
  const _QueuePanel({super.key, required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          '待播清单',
          style: TextStyle(color: spec.text.withValues(alpha: 0.6), fontSize: 13),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: player.queue.length,
            itemBuilder: (context, i) {
              final t = player.queue[i];
              final active = i == player.queueIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => player.playTrack(t, context: player.queue),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight:
                                    active ? FontWeight.w600 : FontWeight.w400,
                                color: active ? spec.accent : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              t.artists,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (active)
                        Icon(Icons.volume_up_rounded,
                            size: 18, color: spec.accent),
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

/// 底部控制区：进度条 + 走带 + 音量 + 工具行。
class _Controls extends StatelessWidget {
  const _Controls({
    required this.player,
    required this.panel,
    required this.onPanel,
  });

  final PlayerService player;
  final _Panel panel;
  final ValueChanged<_Panel> onPanel;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Scrubber(player: player),
        const SizedBox(height: 16),

        // 走带：上一首 / 播放 / 下一首（TuneFree 主播放键 80dp）
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _Transport(icon: Icons.skip_previous_rounded, size: 40,
                onTap: player.previous),
            _PlayButton(player: player),
            _Transport(icon: Icons.skip_next_rounded, size: 40,
                onTap: player.next),
          ],
        ),
        const SizedBox(height: 12),

        // 音量条
        _Volume(player: player),
        const SizedBox(height: 8),

        // 工具行：封面 / 歌词 / 队列
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _Tool(icon: Icons.album_rounded, label: '封面',
                active: panel == _Panel.artwork,
                color: spec.accent, onTap: () => onPanel(_Panel.artwork)),
            _Tool(icon: Icons.format_quote_rounded, label: '歌词',
                active: panel == _Panel.lyrics,
                color: spec.accent, onTap: () => onPanel(_Panel.lyrics)),
            _Tool(icon: Icons.queue_music_rounded, label: '队列',
                active: panel == _Panel.queue,
                color: spec.accent, onTap: () => onPanel(_Panel.queue)),
          ],
        ),
      ],
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.icon, required this.size, required this.onTap});
  final IconData icon;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Icon(icon, size: size, color: Colors.white),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: player.togglePlay,
      child: Container(
        width: Tok.playButton,
        height: Tok.playButton,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: player.loading
            ? const Padding(
                padding: EdgeInsets.all(22),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF1D1D1F),
                ),
              )
            : StreamBuilder(
                stream: player.stateStream,
                builder: (context, snap) {
                  final playing = snap.data?.playing ?? false;
                  return Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 44,
                    color: const Color(0xFF1D1D1F),
                  );
                },
              ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 22, color: active ? color : Colors.white.withValues(alpha: 0.6)),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: active ? color : Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// 进度条：3dp 轨道 + 时间，右侧剩余时间。
class _Scrubber extends StatefulWidget {
  const _Scrubber({required this.player});
  final PlayerService player;

  @override
  State<_Scrubber> createState() => _ScrubberState();
}

class _ScrubberState extends State<_Scrubber> {
  bool _dragging = false;
  double? _dragFraction;

  @override
  Widget build(BuildContext context) {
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
            final fraction = _dragging ? (_dragFraction ?? live) : live;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final width = box.maxWidth;
                    void update(Offset local) {
                      setState(() {
                        _dragging = true;
                        _dragFraction = (local.dx / width).clamp(0.0, 1.0);
                      });
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (_) => update(Offset.zero),
                      onHorizontalDragUpdate: (d) => update(d.localPosition),
                      onHorizontalDragEnd: (_) {
                        final f = _dragFraction;
                        if (f != null && total.inMilliseconds > 0) {
                          p.seek(Duration(
                            milliseconds: (total.inMilliseconds * f).round(),
                          ));
                        }
                        setState(() {
                          _dragging = false;
                          _dragFraction = null;
                        });
                      },
                      onTapDown: (d) {
                        if (total.inMilliseconds <= 0) return;
                        final f = (d.localPosition.dx / width).clamp(0.0, 1.0);
                        p.seek(Duration(
                          milliseconds: (total.inMilliseconds * f).round(),
                        ));
                      },
                      child: SizedBox(
                        height: 20,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: fraction,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            if (_dragging)
                              Positioned(
                                left: (width * fraction - 6).clamp(0.0, width - 12),
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(_fmt(pos), style: _timeStyle()),
                    const Spacer(),
                    Text('−${_fmt(total - pos)}', style: _timeStyle()),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  TextStyle _timeStyle() => TextStyle(
        fontSize: 12,
        color: Colors.white.withValues(alpha: 0.55),
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      );

  String _fmt(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final m = safe.inMinutes;
    final s = safe.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// 音量条。
class _Volume extends StatelessWidget {
  const _Volume({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final v = player.volume;
    return Row(
      children: [
        Icon(Icons.volume_down_rounded, size: 16,
            color: Colors.white.withValues(alpha: 0.6)),
        const SizedBox(width: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              void set(double x) => player.setVolume((x / width).clamp(0.0, 1.0));
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => set(d.localPosition.dx),
                onTapDown: (d) => set(d.localPosition.dx),
                child: SizedBox(
                  height: 20,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: v,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Icon(Icons.volume_up_rounded, size: 16,
            color: Colors.white.withValues(alpha: 0.6)),
      ],
    );
  }
}
