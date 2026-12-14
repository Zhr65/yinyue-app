/// 播放页。设计：聚焦歌词（方案 A）
///
/// 布局来自 _design/variant-focus.png，垂直预算：
///   顶栏 54 / 封面 90-304 / 标题 332 / 副标题 354
///   歌词 366-634 / 进度 646 / 控件 672-732 / 底栏 748-804
///
/// 三个创新点：
///   1. 封面倒影 + 多层投影（立体感）
///   2. 歌词模糊分层（非透明度分层）
///   3. 进度条段落节拍点
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/player.dart';
import '../core/theme.dart';
import 'lyrics_view.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, required this.lyrics});

  final List<LyricLine> lyrics;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final track = player.current;

    if (track == null) {
      return const _EmptyPlayer();
    }

    return Stack(
      children: [
        _FluidBackground(colors: player.colors),
        SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final h = box.maxHeight;
              // 小屏时整体压缩
              final scale = (h / 844).clamp(0.82, 1.0);
              return Column(
                children: [
                  _TopBar(track: track),
                  _CoverArea(track: track, scale: scale),
                  _TitleArea(track: track),
                  Expanded(
                    child: lyrics.isEmpty
                        ? const _LoadingLyrics()
                        : LyricsView(
                            lines: lyrics,
                            positionStream: player.positionStream,
                            textColor:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white
                                    : const Color(0xFF1D1D1F),
                            onSeek: player.seek,
                          ),
                  ),
                  _ProgressBar(player: player),
                  _Controls(player: player),
                  SizedBox(height: 8 * scale),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================ 背景
class _FluidBackground extends StatefulWidget {
  const _FluidBackground({required this.colors});
  final ArtworkColors colors;

  @override
  State<_FluidBackground> createState() => _FluidBackgroundState();
}

class _FluidBackgroundState extends State<_FluidBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.colors.primary;
    final s = widget.colors.secondary;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            // 底色
            ColoredBox(color: Color.lerp(s, Colors.black, 0.72)!),
            // 流动色块
            _blob(p, Alignment(-0.6 + t * 0.32, -0.7 + t * 0.24), 0.85),
            _blob(s, Alignment(0.7 - t * 0.28, 0.2 + t * 0.22), 0.72),
            _blob(p, Alignment(-0.3 + t * 0.24, 0.9 - t * 0.18), 0.62),
            // 暗角
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 1.15,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.62),
                  ],
                  stops: const [0.32, 1.0],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _blob(Color color, Alignment align, double opacity) {
    return Align(
      alignment: align,
      child: FractionallySizedBox(
        widthFactor: 1.25,
        heightFactor: 1.05,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity * 0.55),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================ 顶栏
class _TopBar extends StatelessWidget {
  const _TopBar({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Row(
        children: [
          const SizedBox(width: Tok.sPage),
          _IconButton(
            icon: Icons.keyboard_arrow_down_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          Text('NOW PLAYING',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.6,
                    color: Colors.white.withValues(alpha: 0.58),
                  )),
          const Spacer(),
          _IconButton(icon: Icons.more_horiz_rounded, onTap: () {}),
          const SizedBox(width: Tok.sPage),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.09),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.16),
            width: 0.5,
          ),
        ),
        child: Icon(icon, size: 18, color: Colors.white.withValues(alpha: 0.92)),
      ),
    );
  }
}

// ============================================================ 封面
class _CoverArea extends StatelessWidget {
  const _CoverArea({required this.track, required this.scale});
  final Track track;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final api = context.read<MusicApi>();
    final size = 214 * scale;
    final url = api.coverUrl(track.coverURL);

    return Padding(
      padding: EdgeInsets.only(top: 36 * scale),
      child: Column(
        children: [
          _CoverImage(url: url, size: size),
          const SizedBox(height: 12),
          _CoverReflection(url: url, size: size),
        ],
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage({required this.url, required this.size});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tok.rCover),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 28,
            spreadRadius: -8,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 64,
            spreadRadius: -16,
            offset: const Offset(0, 32),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Tok.rCover),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CoverImageContent(url: url),
            // 顶部斜向高光
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.42],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverImageContent extends StatelessWidget {
  const _CoverImageContent({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const _CoverPlaceholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const _CoverPlaceholder(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _CoverPlaceholder();
      },
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Tok.accent.withValues(alpha: 0.55),
            Tok.accentDeep.withValues(alpha: 0.75),
          ],
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        size: 48,
        color: Colors.white.withValues(alpha: 0.55),
      ),
    );
  }
}

/// 倒影：翻转 + 模糊 + 渐隐蒙版
class _CoverReflection extends StatelessWidget {
  const _CoverReflection({required this.url, required this.size});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.38,
      child: ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.transparent],
          stops: [0.0, 0.62],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: Transform.scale(
          scaleY: -1,
          alignment: Alignment.topCenter,
          child: Opacity(
            opacity: 0.22,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Tok.rCover),
                child: SizedBox(
                  width: size,
                  height: size,
                  child: _CoverImageContent(url: url),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================ 标题
class _TitleArea extends StatelessWidget {
  const _TitleArea({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Column(
        children: [
          Text(
            track.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            track.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ 进度
class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.player});
  final PlayerService player;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  /// 段落节拍点（主歌/副歌/间奏）。这里按比例示意，
  /// 真实实现应该从 LRC 的空行或副歌标记推导。
  static const _marks = [0.18, 0.32, 0.48, 0.62, 0.78, 0.92];

  @override
  Widget build(BuildContext context) {
    final p = widget.player;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Tok.sPage, 8, Tok.sPage, 0),
      child: Column(
        children: [
          StreamBuilder<Duration>(
            stream: p.durationStream,
            builder: (context, durSnap) {
              final total = durSnap.data ?? Duration.zero;
              return StreamBuilder<Duration>(
                stream: p.positionStream,
                builder: (context, posSnap) {
                  final pos = posSnap.data ?? Duration.zero;
                  final frac = total.inMilliseconds > 0
                      ? (pos.inMilliseconds / total.inMilliseconds)
                          .clamp(0.0, 1.0)
                      : 0.0;
                  return Column(
                    children: [
                      _Bar(
                        fraction: frac,
                        marks: _marks,
                        total: total,
                        onSeek: (f) {
                          if (total.inMilliseconds > 0) {
                            p.seek(Duration(
                              milliseconds:
                                  (total.inMilliseconds * f).round(),
                            ));
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(pos),
                              style: _timeStyle()),
                          Text(_fmt(total),
                              style: _timeStyle()),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  TextStyle _timeStyle() => TextStyle(
        fontSize: 11,
        color: Colors.white.withValues(alpha: 0.45),
        fontFeatures: const [ui.FontFeature.tabularFigures()],
        fontWeight: FontWeight.w500,
      );

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class _Bar extends StatefulWidget {
  const _Bar({
    required this.fraction,
    required this.marks,
    required this.total,
    required this.onSeek,
  });

  final double fraction;
  final List<double> marks;
  final Duration total;
  final ValueChanged<double> onSeek;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;

        void seekTo(Offset local) {
          final f = (local.dx / width).clamp(0.0, 1.0);
          widget.onSeek(f);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => setState(() => _dragging = true),
          onHorizontalDragEnd: (_) => setState(() => _dragging = false),
          onHorizontalDragUpdate: (d) => seekTo(d.localPosition),
          onTapDown: (d) => seekTo(d.localPosition),
          child: SizedBox(
            height: 20,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // 轨道
                Container(
                  height: _dragging ? 6 : 3,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // 已播放
                FractionallySizedBox(
                  widthFactor: widget.fraction,
                  child: Container(
                    height: _dragging ? 6 : 3,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xBFFFFFFF), Colors.white],
                      ),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.45),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),
                // 段落点
                for (final m in widget.marks)
                  Positioned(
                    left: width * m - 2.5,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (widget.fraction - m).abs() < 0.04
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.45),
                        boxShadow: (widget.fraction - m).abs() < 0.04
                            ? [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================ 控件
class _Controls extends StatelessWidget {
  const _Controls({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Tok.sPage, 14, Tok.sPage, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _FlatButton(
            icon: player.liked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: player.liked ? Tok.accent : Colors.white.withValues(alpha: 0.80),
            onTap: player.toggleLike,
          ),
          _FlatButton(
            icon: Icons.skip_previous_rounded,
            color: Colors.white.withValues(alpha: 0.82),
            size: 28,
            onTap: player.previous,
          ),
          _PlayButton(player: player),
          _FlatButton(
            icon: Icons.skip_next_rounded,
            color: Colors.white.withValues(alpha: 0.82),
            size: 28,
            onTap: player.next,
          ),
          _FlatButton(
            icon: Icons.queue_music_rounded,
            color: Colors.white.withValues(alpha: 0.80),
            onTap: () => _showQueue(context, player),
          ),
        ],
      ),
    );
  }

  void _showQueue(BuildContext context, PlayerService player) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _QueueSheet(player: player),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: player.togglePlay,
      child: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.95),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.50),
              blurRadius: 20,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: player.loading
            ? const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(Color(0xFF0B0B0D)),
                ),
              )
            : StreamBuilder(
                stream: player.stateStream,
                builder: (context, snap) {
                  final state = snap.data;
                  final playing = state?.playing ?? false;
                  return Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 32,
                    color: const Color(0xFF0B0B0D),
                  );
                },
              ),
      ),
    );
  }
}

class _FlatButton extends StatelessWidget {
  const _FlatButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.size = 24,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

// ============================================================ 队列
class _QueueSheet extends StatelessWidget {
  const _QueueSheet({required this.player});
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Color(0xFF141418),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tok.sPage),
            child: Row(
              children: [
                Text('播放队列',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        )),
                const Spacer(),
                Text('${player.queue.length} 首',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.45),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: player.queue.length,
              itemBuilder: (context, i) {
                final t = player.queue[i];
                final active = i == player.queueIndex;
                return ListTile(
                  dense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: Tok.sPage),
                  leading: SizedBox(
                    width: 20,
                    child: active
                        ? const Icon(Icons.volume_up_rounded,
                            size: 16, color: Tok.accent)
                        : Text('${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.35),
                            )),
                  ),
                  title: Text(
                    t.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active
                          ? Tok.accent
                          : Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  subtitle: Text(
                    t.artists,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.42),
                    ),
                  ),
                  onTap: () {
                    player.playTrack(t, context: player.queue);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================ 空状态
class _EmptyPlayer extends StatelessWidget {
  const _EmptyPlayer();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.music_note_rounded,
              size: 56,
              color: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.color
                  ?.withValues(alpha: 0.22)),
          const SizedBox(height: 14),
          Text('还没有在播放的歌',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _LoadingLyrics extends StatelessWidget {
  const _LoadingLyrics();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '暂无歌词',
        style: TextStyle(
          fontSize: 14,
          color: Colors.white.withValues(alpha: 0.30),
        ),
      ),
    );
  }
}
