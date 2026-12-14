/// 播放器服务。
///
/// 关键设计（来自后端实测）：
///   /api/play 返回的是**上游 CDN 直链**，不是服务器代理地址。
///   所以这里直接把 URL 交给 just_audio，音频走用户自己的带宽。
library;

import 'dart:async';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color, NetworkImage;
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';

import 'api.dart';
import 'models.dart';

/// 封面取色。移植 Coda 的 ArtworkPalette（饱和度加权）。
class ArtworkColors {
  final Color primary;
  final Color secondary;
  const ArtworkColors(this.primary, this.secondary);

  static const fallback = ArtworkColors(
    Color(0xFF2A2A33),
    Color(0xFF17171C),
  );
}

class PlayerService extends ChangeNotifier {
  PlayerService(this.api);

  final MusicApi api;
  final AudioPlayer _player = AudioPlayer();

  // ---------- 当前状态 ----------
  Track? _current;
  Track? get current => _current;

  List<Track> _queue = [];
  List<Track> get queue => List.unmodifiable(_queue);

  int _queueIndex = -1;
  int get queueIndex => _queueIndex;

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  ArtworkColors _colors = ArtworkColors.fallback;
  ArtworkColors get colors => _colors;

  bool _liked = false;
  bool get liked => _liked;

  /// 当前播放位置（给歌词高亮用）
  Duration _position = Duration.zero;
  Duration get position => _position;

  Duration _duration = Duration.zero;
  Duration get duration => _duration;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration> get durationStream =>
      _player.durationStream.where((d) => d != null).cast<Duration>();
  Stream<PlayerState> get stateStream => _player.playerStateStream;
  bool get playing => _player.playing;

  StreamSubscription? _completeSub;

  Future<void> init() async {
    _completeSub = _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        next();
      }
    });
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  /// 播放一首歌。会替换整个队列。
  Future<void> playTrack(Track track, {List<Track>? context}) async {
    if (context != null && context.isNotEmpty) {
      _queue = List.of(context);
      _queueIndex = _queue.indexWhere((t) => t.id == track.id);
      if (_queueIndex < 0) {
        _queue = [track];
        _queueIndex = 0;
      }
    } else {
      _queue = [track];
      _queueIndex = 0;
    }
    await _load(track);
  }

  /// 播放并替换队列，从第一首开始
  Future<void> playAll(List<Track> tracks) async {
    if (tracks.isEmpty) return;
    _queue = List.of(tracks);
    _queueIndex = 0;
    await _load(tracks.first);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    if (_queueIndex + 1 >= _queue.length) {
      // 循环回第一首
      _queueIndex = 0;
    } else {
      _queueIndex++;
    }
    await _load(_queue[_queueIndex]);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      return;
    }
    _queueIndex = _queueIndex > 0 ? _queueIndex - 1 : _queue.length - 1;
    await _load(_queue[_queueIndex]);
  }

  /// 核心：取地址 → 交给播放器 → 取封面颜色
  Future<void> _load(Track track) async {
    _current = track;
    _loading = true;
    _error = null;
    _liked = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();

    try {
      final info = await api.play(track.id);
      debugPrint('[play] ${track.name} → ${info.qualityLabel} '
          '${Uri.parse(info.url).host}');

      await _player.setUrl(info.url);
      await _player.play();

      _loading = false;
      notifyListeners();

      // 取封面主色（异步，不阻塞播放）
      _extractColors(track);
    } catch (e) {
      _loading = false;
      _error = e is ApiException ? e.message : '播放失败：$e';
      debugPrint('[play] error: $_error');
      notifyListeners();
    }
  }

  Future<void> _extractColors(Track track) async {
    final url = api.coverUrl(track.coverURL);
    if (url.isEmpty) {
      _colors = ArtworkColors.fallback;
      notifyListeners();
      return;
    }
    try {
      final provider = NetworkImage(url);
      final palette = await PaletteGenerator.fromImageProvider(
        provider,
        size: const Size(80, 80),
        maximumColorCount: 12,
      );
      final dominant = palette.dominantColor?.color;
      final vibrant = palette.vibrantColor?.color ?? palette.mutedColor?.color;
      _colors = ArtworkColors(
        dominant ?? ArtworkColors.fallback.primary,
        vibrant ?? ArtworkColors.fallback.secondary,
      );
    } catch (_) {
      _colors = ArtworkColors.fallback;
    }
    if (_current?.id == track.id) notifyListeners();
  }

  Future<void> togglePlay() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      if (_current == null && _queue.isNotEmpty) {
        await _load(_queue.first);
      } else {
        await _player.play();
      }
    }
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    notifyListeners();
  }

  void toggleLike() {
    _liked = !_liked;
    notifyListeners();
  }

  /// 让外部（歌词组件）能拿到播放进度流
  Stream<Duration> get position$ => _player.positionStream;

  void updatePosition(Duration d) {
    _position = d;
  }

  void updateDuration(Duration d) {
    if (d != _duration) {
      _duration = d;
      notifyListeners();
    }
  }
}
