/// 客户端音源聚合器：不经过任何自建服务器，搜索 / 播放 / 歌词全部直连平台。
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'errors.dart';
import 'models.dart';
import 'sources/kuwo_source.dart';
import 'sources/netease_source.dart';
import 'sources/qq_source.dart';
import 'sources/source.dart';

export 'errors.dart';

class MusicApi extends ChangeNotifier {
  MusicApi({List<MusicSource>? sources})
      : sources = sources ?? [NeteaseSource(), QqSource(), KuwoSource()] {
    for (final s in this.sources) {
      s.addListener(_onSourceChanged);
    }
  }

  final List<MusicSource> sources;
  bool _restored = false;

  void _onSourceChanged() => notifyListeners();

  /// 恢复各平台登录态（启动时调用一次）。
  Future<void> restore() async {
    if (_restored) return;
    _restored = true;
    await Future.wait(sources.map((s) async {
      try {
        await s.restore();
      } catch (_) {}
    }));
    notifyListeners();
  }

  MusicSource? sourceOf(String code) {
    for (final s in sources) {
      if (s.code == code) return s;
    }
    return null;
  }

  /// 聚合搜索：各平台并行，按轮询方式合并，避免某一家占满前面。
  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return [];
    Future<List<Track>> run(MusicSource s) async {
      try {
        return await s.search(kw, limit: limit);
      } catch (_) {
        return <Track>[];
      }
    }

    final lists = await Future.wait(sources.map(run));
    final out = <Track>[];
    var index = 0;
    while (out.length < limit) {
      var added = false;
      for (final list in lists) {
        if (index < list.length) {
          out.add(list[index]);
          added = true;
          if (out.length >= limit) break;
        }
      }
      if (!added) break;
      index++;
    }
    return out;
  }

  Future<PlayInfo> play(Track track, {String quality = 'exhigh'}) async {
    final source = sourceOf(track.source);
    if (source == null) {
      throw ApiException('未知音源：${track.source}');
    }
    return source.play(track, quality: quality);
  }

  Future<String?> lyrics(Track track) async {
    final source = sourceOf(track.source);
    if (source == null) return null;
    try {
      return await source.lyrics(track);
    } catch (_) {
      return null;
    }
  }

  /// 封面 URL。各平台现在直接返回完整地址。
  String coverUrl(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw;
    return raw;
  }

  /// 当前可用音源名称（健康检查 / 设置页显示）。
  Future<List<String>> health() async => sources.map((s) => s.name).toList();

  @override
  void dispose() {
    for (final s in sources) {
      s.removeListener(_onSourceChanged);
    }
    super.dispose();
  }
}
