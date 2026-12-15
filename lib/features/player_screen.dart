/// 播放页，对齐 Coda NowPlayingView（iPhone 竖屏）：
///
/// 布局（Coda 默认：歌词模式，大封面已收起）：
///   VStack(spacing: 8/16)
///     曲目头：72 封面 + 歌名（title3 semibold）+ 歌手（title3）
///             右侧：收藏 + 更多
///     歌词面板（AppleMusicLyricsColumn：左对齐，36–48pt 加粗，
///               行距 25*fontSize/36，当前行 1.0 不透明，未唱 0.30，
///               非当前行 blur = min(3.5, |distance|*0.65)）
///     底部控制层（浮动）：
///       进度条：5pt 轨道，白色 0.25，拖动 13pt 圆点，时间 caption 等宽 0.55
///       走带：随机 17 / 上一首 28 / 播放暂停 40 / 下一首 28 / 循环 17
///       音量条：speaker 13 + 轨道 + 音量图标
///       工具条：歌词 / 待播清单 / 评论
/// 顶部有下拉把手，整页暗色，背景为封面驱动的流体色。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/player.dart';
import '../core/skin_scope.dart';
import '../shared/widgets.dart';
import 'lyrics_view.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  /// true = 显示大封面（封面模式），false = 显示歌词（Coda 默认）。
  bool _showArtwork = false;

  /// 待播清单是否打开。
  bool _showQueue = false;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.current;
    final spec = SkinScope.of(context);

    if (track == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('未在播放',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
        ),
      );
    }

    final api = context.read<MusicApi>();
    final cover = api.coverUrl(track.coverURL);
    final lyrics = player.lyricsRaw == null
        ? <LyricLine>[]
        : parseLrc(player.lyricsRaw!);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _FluidBackground(colors: player.colors, cover: cover),
          SafeArea(
            child: Column(
              children: [
                // 顶部下拉把手（Coda：顶部 34pt 内边距）
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragEnd: (d) {
                    if ((d.primaryVelocity ?? 0) > 200) {
                      Navigator.of(context).maybePop();
                    }
                  },
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox(
                    height: 34,
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),

                // 曲目头：72 封面 + 标题 + 操作
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _showArtwork = !_showArtwork),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: CoverArt(url: cover, radius: 0, iconSize: 28),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              track.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.artists,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _HeadAction(
                        icon: player.liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: player.liked ? spec.accent : Colors.white,
                        onTap: player.toggleLike,
                      ),
                      _HeadAction(
                        icon: Icons.more_horiz_rounded,
                        color: Colors.white,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 内容面板：封面 / 歌词 / 队列
                Expanded(
                  child: _showQueue
                      ? _QueuePanel(player: player)
                      : _showArtwork
                          ? _ArtworkPanel(cover: cover, playing: player.playing)
                          : lyrics.isEmpty
                              ? _NoLyrics()
                              : LyricsView(
                                  lines: lyrics,
                                  positionStream: player.positionStream,
                                  textColor: Colors.white,
                                  onSeek: player.seek,
                                ),
                ),

                // 底部控制层（对应 Coda playbackControls）
                _PlaybackControls(
                  player: player,
                  showQueue: _showQueue,
                  onToggleQueue: () => setState(() => _showQueue = !_showQueue),
                  showLyrics: !_showArtwork && !_showQueue,
                  onToggleLyrics: () {
                    setState(() {
                      _showQueue = false;
                      _showArtwork = !_showArtwork;
                    });
                  },
                  onOpenArtwork: () {
                    setState(() {
                      _showQueue = false;
                      _showArtwork = true;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ 背景
/// 封面驱动的流体色背景（对应 NowPlayingFluidBackground）：
/// 暗色基底 + 封面主色/辅色的大色块 + 暗角。
class _FluidBackground extends StatelessWidget {
  const _FluidBackground({required this.colors, required this.cover});
  final ArtworkColors colors;
  final String cover;

  @override
  Widget build(BuildContext context) {
    final base = Color.lerp(colors.secondary, Colors.black, 0.78)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        // 封面本身高度模糊后做底，模拟流体
        if (cover.isNotEmpty)
          Opacity(
            opacity: 0.35,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Image.network(
                cover,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        _blob(colors.primary, const Alignment(-0.6, -0.7), 0.45),
        _blob(colors.secondary, const Alignment(0.8, 0.4), 0.35),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.25),
                Colors.black.withValues(alpha: 0.55),
              ],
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

class _HeadAction extends StatelessWidget {
  const _HeadAction({
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }
}

// ============================================================ 封面模式
class _ArtworkPanel extends StatelessWidget {
  const _ArtworkPanel({required this.cover, required this.playing});
  final String cover;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedScale(
            scale: playing ? 1 : 0.95,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 36,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: CoverArt(url: cover, radius: 12, iconSize: 48),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoLyrics extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '暂无歌词',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.6),
          fontSize: 15,
        ),
      ),
    );
  }
}

// ============================================================ 队列
class _QueuePanel extends StatelessWidget {
  const _QueuePanel({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
          child: Text(
            '待播清单',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 8),
            itemCount: player.queue.length,
            itemBuilder: (context, i) {
              final t = player.queue[i];
              final active = i == player.queueIndex;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  player.playTrack(t, context: player.queue);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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
                                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                                color: active ? spec.accent : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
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
                        Icon(Icons.volume_up_rounded, size: 18, color: spec.accent),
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

// ============================================================ 控制层
class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({
    required this.player,
    required this.showQueue,
    required this.onToggleQueue,
    required this.showLyrics,
    required this.onToggleLyrics,
    required this.onOpenArtwork,
  });

  final PlayerService player;
  final bool showQueue;
  final VoidCallback onToggleQueue;
  final bool showLyrics;
  final VoidCallback onToggleLyrics;
  final VoidCallback onOpenArtwork;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.of(context).size.width < 356 ? 0.9 : 1.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 进度条
          _Scrubber(player: player),
          SizedBox(height: 16 * scale),

          // 走带控制：随机 / 上一首 / 播放 / 下一首 / 循环
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TransportButton(
                icon: Icons.shuffle_rounded,
                size: 17 * scale,
                active: player.shuffleEnabled,
                onTap: player.toggleShuffle,
              ),
              _TransportButton(
                icon: Icons.skip_previous_rounded,
                size: 28 * scale,
                onTap: player.previous,
              ),
              _PlayPauseButton(player: player, scale: scale),
              _TransportButton(
                icon: Icons.skip_next_rounded,
                size: 28 * scale,
                onTap: player.next,
              ),
              _TransportButton(
                icon: player.repeatMode == 2
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                size: 17 * scale,
                active: player.repeatMode != 0,
                onTap: player.cycleRepeatMode,
              ),
            ],
          ),

          SizedBox(height: 20 * scale),

          // 音量条
          _VolumeSlider(player: player),

          const SizedBox(height: 12),

          // 工具条：歌词 / 待播清单
          Row(
            children: [
              const Spacer(),
              _UtilityButton(
                icon: Icons.list_rounded,
                label: '待播清单',
                active: showQueue,
                onTap: onToggleQueue,
              ),
              const SizedBox(width: 24),
              _UtilityButton(
                icon: Icons.format_quote_rounded,
                label: '歌词',
                active: showLyrics,
                onTap: onToggleLyrics,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final double size;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Center(
          child: Icon(
            icon,
            size: size,
            color: active ? spec.accent : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.player, required this.scale});
  final PlayerService player;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: player.togglePlay,
      child: SizedBox(
        width: 72,
        height: 56,
        child: Center(
          child: player.loading
              ? const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : StreamBuilder(
                  stream: player.stateStream,
                  builder: (context, snap) {
                    final playing = snap.data?.playing ?? false;
                    return Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 40 * scale,
                      color: Colors.white,
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _UtilityButton extends StatelessWidget {
  const _UtilityButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = SkinScope.of(context);
    return Semantics(
      label: label,
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            size: 22,
            color: active ? spec.accent : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// 进度条（对应 NowPlayingScrubber）：
/// 轨道 5pt，未播放 white 0.25，已播放白色，拖动时显示 13pt 圆点；
/// 时间标签 caption 等宽 0.55，右侧显示剩余时间（−mm:ss）。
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
                        height: 24,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: fraction,
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            if (_dragging)
                              Positioned(
                                left: (width * fraction - 6.5).clamp(0.0, width - 13),
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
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
                    Text(_fmt(pos),
                        style: _timeStyle()),
                    const Spacer(),
                    Text('−${_fmt(total - pos)}',
                        style: _timeStyle()),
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

/// 音量条（对应 Coda volumeControl）。
class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final v = player.volume;
    return Row(
      children: [
        Icon(Icons.volume_mute_rounded,
            size: 13, color: Colors.white.withValues(alpha: 0.6)),
        const SizedBox(width: 12),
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
                  height: 24,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: v,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(3),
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
        const SizedBox(width: 12),
        Icon(
          v == 0
              ? Icons.volume_off_rounded
              : (v < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded),
          size: 13,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ],
    );
  }
}
