/// 歌词视图：左侧强调色竖条标记当前行，周围渐隐 + 轻微模糊。
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 一行歌词
class LyricLine {
  final Duration time;
  final String text;
  const LyricLine(this.time, this.text);
}

/// LRC 解析：[00:12.34] 歌词，支持一行多个时间标签。
List<LyricLine> parseLrc(String raw) {
  final out = <LyricLine>[];
  final timeReg = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
  for (final line in raw.split('\n')) {
    final matches = timeReg.allMatches(line).toList();
    if (matches.isEmpty) continue;
    final text = line.substring(matches.last.end).trim();
    if (text.isEmpty) continue;
    final credit = RegExp(
      r'^(作词|作曲|词|曲|编曲|制作人|监制|吉他|贝斯|鼓|键盘|弦乐|录音|混音|母带|和声|出品|发行|统筹|策划|封面|词曲|OP|SP)[：:\s]',
    );
    if (text.contains('歌詞來自') ||
        (text.length < 60 && credit.hasMatch(text))) {
      continue;
    }
    for (final match in matches) {
      final min = int.tryParse(match.group(1) ?? '0') ?? 0;
      final sec = int.tryParse(match.group(2) ?? '0') ?? 0;
      final fracStr = match.group(3) ?? '0';
      final ms =
          int.tryParse(fracStr.padRight(3, '0').substring(0, 3)) ?? 0;
      out.add(LyricLine(
        Duration(minutes: min, seconds: sec, milliseconds: ms),
        text,
      ));
    }
  }
  out.sort((a, b) => a.time.compareTo(b.time));
  return out;
}

class LyricsView extends StatefulWidget {
  const LyricsView({
    super.key,
    required this.lines,
    required this.positionStream,
    required this.textColor,
    this.accentColor,
    this.onSeek,
  });

  final List<LyricLine> lines;
  final Stream<Duration> positionStream;
  final Color textColor;
  final Color? accentColor;
  final ValueChanged<Duration>? onSeek;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final _scroll = ScrollController();
  final _keys = <GlobalKey>[];
  StreamSubscription<Duration>? _posSub;

  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _buildKeys();
    _subscribe();
  }

  void _buildKeys() {
    _keys
      ..clear()
      ..addAll(List.generate(widget.lines.length, (_) => GlobalKey()));
  }

  void _subscribe() {
    _posSub?.cancel();
    _posSub = widget.positionStream.listen(_onPosition);
  }

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lines.length != widget.lines.length ||
        oldWidget.lines != widget.lines) {
      _buildKeys();
      _activeIndex = 0;
    }
    if (oldWidget.positionStream != widget.positionStream) {
      _subscribe();
    }
  }

  void _onPosition(Duration pos) {
    if (!mounted) return;
    final idx = _indexAt(pos);
    final changed = idx != _activeIndex;
    setState(() => _activeIndex = idx);
    if (changed) _scrollToActive();
  }

  int _indexAt(Duration pos) {
    if (widget.lines.isEmpty) return 0;
    var idx = 0;
    for (var i = 0; i < widget.lines.length; i++) {
      if (widget.lines[i].time <= pos) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }

  void _scrollToActive() {
    if (!_scroll.hasClients) return;
    final key = _keys[_activeIndex.clamp(0, _keys.length - 1)];
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
      alignment: 0.34,
    );
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lyrics_outlined,
              size: 40,
              color: widget.textColor.withValues(alpha: 0.26),
            ),
            const SizedBox(height: 14),
            Text(
              '暂无歌词',
              style: TextStyle(
                color: widget.textColor.withValues(alpha: 0.50),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    final accent = widget.accentColor ?? widget.textColor;

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final fontSize =
            width < 480 ? 25.0 : width < 760 ? 29.0 : 36.0;
        final gap = fontSize * 0.82;

        return ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
            stops: [0.0, 0.11, 0.86, 1.0],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: ListView.builder(
            controller: _scroll,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: math.max(40, box.maxHeight * 0.30),
              bottom: box.maxHeight * 0.50,
            ),
            itemCount: widget.lines.length,
            itemBuilder: (context, i) {
              final distance = i - _activeIndex;
              final isActive = i == _activeIndex;
              final visualDistance = distance.clamp(-8, 8);

              final opacity = isActive
                  ? 1.0
                  : (distance < 0
                      ? 0.24
                      : (0.56 - distance.abs() * 0.045)
                          .clamp(0.24, 0.56));
              final blur = isActive
                  ? 0.0
                  : (visualDistance.abs() * 0.55).clamp(0.0, 2.2);

              Widget text = Text(
                widget.lines[i].text,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  height: 1.35,
                  letterSpacing: -0.2,
                  color: widget.textColor.withValues(alpha: opacity),
                ),
              );

              if (isActive) {
                text = DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: widget.textColor.withValues(alpha: 0.16),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: text,
                );
              }

              if (blur > 0.05) {
                text = ImageFiltered(
                  imageFilter:
                      ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: text,
                );
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onSeek?.call(widget.lines[i].time),
                child: Container(
                  key: _keys[i],
                  width: double.infinity,
                  padding: EdgeInsets.only(bottom: gap),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 14,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: EdgeInsets.only(
                                top: fontSize * 0.22,
                                right: 10,
                              ),
                              width: isActive ? 3 : 0,
                              height: isActive ? fontSize * 0.9 : 0,
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Expanded(
                            child: AnimatedScale(
                              scale: isActive ? 1.0 : 0.99,
                              alignment: Alignment.centerLeft,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOut,
                              child: text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
