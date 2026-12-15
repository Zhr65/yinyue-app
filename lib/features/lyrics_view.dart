/// 歌词视图，对齐 Coda 的 AppleMusicLyricsColumn：
///
///   字号：min(48, max(36, 36 + (width - 600) * 0.035))，手机竖屏取 36
///   字重：bold，左对齐
///   行距：25 * fontSize / 36
///   当前行：不透明 1.0，带白色 0.14 光晕
///   未唱/已唱行：0.30
///   后续行：max(0.30, 0.58 - |distance| * 0.055)
///   模糊：min(3.5, |distance| * 0.65)
///   视口渐隐：顶部 10% 渐入，底部 10% 渐出
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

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
  final _scroll = ScrollController();
  final _keys = <GlobalKey>[];

  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _keys.addAll(List.generate(widget.lines.length, (_) => GlobalKey()));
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
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeInOut,
      alignment: 0.36,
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
            color: widget.textColor.withValues(alpha: 0.6),
            fontSize: 15,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final fontSize =
            (36 + (width - 600) * 0.035).clamp(36.0, 48.0).roundToDouble();
        final gap = 25 * fontSize / 36;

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
            stops: [0.0, 0.10, 0.90, 1.0],
          ).createShader(rect),
          blendMode: BlendMode.dstIn,
          child: ListView.builder(
            controller: _scroll,
            padding: EdgeInsets.only(
              top: box.maxHeight * 0.36,
              bottom: box.maxHeight * 0.64,
              left: 24,
              right: 24,
            ),
            itemCount: widget.lines.length,
            itemBuilder: (context, i) {
              final distance = i - _activeIndex;
              final isActive = i == _activeIndex;
              final visualDistance = distance.clamp(-6, 6);

              final opacity = isActive
                  ? 1.0
                  : (distance < 0
                      ? 0.30
                      : (0.58 - distance.abs() * 0.055).clamp(0.30, 0.58));
              final blur = isActive
                  ? 0.0
                  : (visualDistance.abs() * 0.65).clamp(0.0, 3.5);

              Widget text = Text(
                widget.lines[i].text,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: widget.textColor.withValues(alpha: opacity),
                ),
              );

              if (isActive) {
                text = DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: widget.textColor.withValues(alpha: 0.14),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: text,
                );
              }

              if (blur > 0.05) {
                text = ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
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
                  child: AnimatedScale(
                    scale: isActive ? 1.0 : 0.98,
                    alignment: Alignment.centerLeft,
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    child: text,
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
