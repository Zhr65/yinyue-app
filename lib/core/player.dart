/// 播放器服务。
///
/// 关键设计（来自后端实测）：
///   /api/play 返回的是**上游 CDN 直链**，不是服务器代理地址。
///   所以这里直接把 URL 交给 just_audio，音频走用户自己的带宽。
///
/// 另外这里主动配置 AudioSession：
///   - iOS 必须声明 playback 类别，否则静音开关会静音、锁屏/切后台会停播；
///   - 打开 audioFocus，让来电/其他 App 播放时正常让路；
///   - 这是之前 iPhone 上「点了没声音」的直接原因之一。
library;

import 'dart:async';
import 'dart:ui' show Size;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color, NetworkImage;
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';

import 'api.dart';
import 'library.dart';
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
  PlayerService(this.api, {this.library});

  MusicApi api;
  final LibraryController? library;
  final AudioPlayer _player = AudioPlayer();

  /// 当前歌曲的 LRC 原文，null 表示没有歌词或还没取到。
  String? _lyricsRaw;
  String? get lyricsRaw => _lyricsRaw;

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

  /// 随机播放
  bool _shuffle = false;
  bool get shuffleEnabled => _shuffle;

  /// 0 关闭 / 1 列表循环 / 2 单曲循环
  int _repeat = 1;
  int get repeatMode => _repeat;

  /// 音量 0..1（对应 Coda 的播放页音量条）
  double _volume = 1.0;
  double get volume => _volume;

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
  StreamSubscription? _errorSub;

  Future<void> init() async {
    // iOS 静音键/后台播放的关键：声明为音乐播放会话
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('[player] audio session config failed: $e');
    }

    _completeSub = _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        if (_repeat == 2) {
          _player.seek(Duration.zero);
          _player.play();
        } else if (_repeat == 0 && _queueIndex + 1 >= _queue.length) {
          _player.pause();
        } else {
          next();
        }
      }
    });
    _errorSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace st) {
        _error = '播放出错：$e';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _errorSub?.cancel();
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
    if (_shuffle && _queue.length > 1) {
      var i = _queueIndex;
      while (i == _queueIndex) {
        i = (_queueIndex + 1 + DateTime.now().microsecond % (_queue.length - 1)) %
            _queue.length;
      }
      _queueIndex = i;
    } else if (_queueIndex + 1 >= _queue.length) {
      _queueIndex = 0;
    } else {
      _queueIndex++;
    }
    await _load(_queue[_queueIndex]);
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeat = (_repeat + 1) % 3;
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _player.setVolume(_volume);
    notifyListeners();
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
    _liked = library?.isLiked(track) ?? false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _lyricsRaw = null;
    notifyListeners();

    // 记录最近播放（本地持久化）
    library?.addRecent(track);

    // 歌词异步拉取，不阻塞播放
    _fetchLyrics(track);

    try {
      final info = await api.play(track);
      debugPrint('[play] ${track.name} → ${info.qualityLabel} '
          '${Uri.parse(info.url).host}');

      await _player.setUrl(
        info.url,
        headers: info.headers.isEmpty ? null : info.headers,
      );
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

  Future<void> _fetchLyrics(Track track) async {
    final raw = await api.lyrics(track);
    if (_current?.id != track.id) return;
    _lyricsRaw = raw;
    notifyListeners();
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
    final t = _current;
    if (t == null) return;
    _liked = !_liked;
    library?.toggleLike(t);
    notifyListeners();
  }

  /// 仅用于 UI 预览 / 测试：注入一首当前歌曲，不触发网络与音频加载。
  void seedPreview({
    required Track track,
    List<Track>? queue,
    String? lyrics,
    ArtworkColors? colors,
  }) {
    _current = track;
    _queue = List.of(queue ?? [track]);
    _queueIndex = 0;
    _lyricsRaw = lyrics;
    _colors = colors ?? _colors;
    _loading = false;
    _error = null;
    _liked = library?.isLiked(track) ?? false;
    notifyListeners();
  }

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
