/// 歌词视图。核心创新点：
///
///   1. **模糊分层** —— 不靠降低透明度区分当前行，而是加高斯模糊。
///      当前行锐利，越远越虚（0.5px → 2.2px 递增），比单纯变淡更聚焦。
///   2. **逐字扫光** —— 当前行按演唱进度从左到右点亮。
///   3. **行距公式** —— 25 * fontSize / 36，来自 Coda 的 AppleMusicLyricsColumn。
///
/// 歌词来源：后端 /api/lyrics/<id>（LRC 文本）。当前版本先支持手动传入，
/// 接上 LRC 解析后即可自动滚动。
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 一行歌词
class LyricLine {
  final Duration time;
  final String text;
  const LyricLine(this.time, this.text);
}

/// LRC 解析：[00:12.34] 歌词
List<LyricLine> parseLrc(String raw) {
  final out = <LyricLine>[];
  final reg = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
  for (final line in raw.split('\n')) {
    final match = reg.firstMatch(line);
    if (match == null) continue;
    final min = int.tryParse(match.group(1) ?? '0') ?? 0;
    final sec = int.tryParse(match.group(2) ?? '0') ?? 0;
    final fracStr = match.group(3) ?? '0';
    final ms = int.tryParse(fracStr.padRight(3, '0').substring(0, 3)) ?? 0;
    final text = line.substring(match.end).trim();
    if (text.isEmpty) continue;
    // 过滤元信息行
    if (text.startsWith('作词') ||
        text.startsWith('作曲') ||
        text.startsWith('编曲') ||
        text.startsWith('制作人') ||
        text.contains('歌詞來自')) {
      continue;
    }
    out.add(LyricLine(
      Duration(minutes: min, seconds: sec, milliseconds: ms),
      text,
    ));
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
    this.onSeek,
  });

  final List<LyricLine> lines;
  final Stream<Duration> positionStream;
  final Color textColor;
  final ValueChanged<Duration>? onSeek;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  static const _activeSize = Tok.lyricActiveSize;
  static const _nearSize = Tok.lyricNearSize;
  static const _farSize = Tok.lyricFarSize;

  final _scroll = ScrollController();
  final _keys = <GlobalKey>[];

  int _activeIndex = 0;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _keys.addAll(
      List.generate(widget.lines.length, (_) => GlobalKey()),
    );
    widget.positionStream.listen(_onPosition);
  }

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lines.length != widget.lines.length) {
      _keys
        ..clear()
        ..addAll(List.generate(widget.lines.length, (_) => GlobalKey()));
      _activeIndex = 0;
    }
  }

  void _onPosition(Duration pos) {
    if (!mounted) return;
    final idx = _indexAt(pos);
    final changed = idx != _activeIndex;
    setState(() {
      _position = pos;
      _activeIndex = idx;
    });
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
      duration: const Duration(milliseconds: 520),
      curve: Tok.easeOutExpo,
      alignment: 0.5,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) {
      return Center(
        child: Text(
          '暂无歌词',
          style: TextStyle(
            color: widget.textColor.withValues(alpha: 0.35),
            fontSize: 15,
          ),
        ),
      );
    }

    return ShaderMask(
      // 上下边缘渐隐，避免歌词硬切
      shaderCallback: (rect) {
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
          stops: [0.0, 0.16, 0.84, 1.0],
        ).createShader(rect);
      },
      blendMode: BlendMode.dstIn,
      child: ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.symmetric(
          vertical: MediaQuery.of(context).size.height * 0.28,
          horizontal: 24,
        ),
        itemCount: widget.lines.length,
        itemBuilder: (context, i) {
          final dist = (i - _activeIndex).abs();
          final isActive = i == _activeIndex;

          final size = isActive
              ? _activeSize
              : (dist == 1 ? _nearSize : _farSize);
          final gap = Tok.lyricGap(size);

          // 模糊分层：当前行清晰，越远越虚
          final blur = isActive ? 0.0 : (0.5 + dist * 0.45).clamp(0.5, 2.2);
          final alpha = isActive
              ? 1.0
              : (dist == 1 ? 0.44 : (dist == 2 ? 0.28 : 0.16));

          final progress = isActive
              ? _lineProgress(i, _position)
              : 0.0;

          Widget text = _LyricText(
            text: widget.lines[i].text,
            fontSize: size,
            color: widget.textColor.withValues(alpha: alpha),
            activeColor: widget.textColor,
            progress: progress,
            highlight: isActive,
          );

          if (blur > 0.05) {
            text = ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: text,
            );
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              widget.onSeek?.call(widget.lines[i].time);
            },
            child: Container(
              key: _keys[i],
              padding: EdgeInsets.symmetric(vertical: gap / 2 + 4),
              child: Center(child: text),
            ),
          );
        },
      ),
    );
  }

  /// 当前行的演唱进度 0..1
  double _lineProgress(int index, Duration pos) {
    final start = widget.lines[index].time;
    final end = index + 1 < widget.lines.length
        ? widget.lines[index + 1].time
        : start + const Duration(seconds: 4);
    final span = (end - start).inMilliseconds;
    if (span <= 0) return 1;
    final done = (pos - start).inMilliseconds;
    return (done / span).clamp(0.0, 1.0);
  }
}

/// 单行文字。active 时按 progress 从左到右点亮。
class _LyricText extends StatelessWidget {
  const _LyricText({
    required this.text,
    required this.fontSize,
    required this.color,
    required this.activeColor,
    required this.progress,
    required this.highlight,
  });

  final String text;
  final double fontSize;
  final Color color;
  final Color activeColor;
  final double progress;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: color,
    );

    if (!highlight) {
      return Text(text, style: style, textAlign: TextAlign.center);
    }

    // 逐字扫光：用 ShaderMask 做渐变遮罩
    return ShaderMask(
      shaderCallback: (rect) {
        return LinearGradient(
          colors: [
            activeColor,
            activeColor,
            color.withValues(alpha: 0.35),
            color.withValues(alpha: 0.35),
          ],
          stops: [
            0.0,
            progress,
            (progress + 0.001).clamp(0.0, 1.0),
            1.0,
          ],
        ).createShader(rect);
      },
      blendMode: BlendMode.srcIn,
      child: Text(
        text,
        style: style.copyWith(color: Colors.white),
        textAlign: TextAlign.center,
      ),
    );
  }
}
