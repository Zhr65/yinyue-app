/// 数据模型。音源在客户端内置，`id` 为平台歌曲 ID，`source` 为平台代码。
library;

/// 一首歌。`source` + `id` 唯一确定一个平台上的歌曲。
class Track {
  final String id;
  final String source; // wy / qq / kw
  final String name;
  final String artists;
  final String album;
  final String coverURL;
  final double duration; // 秒。
  final int fee;

  const Track({
    required this.id,
    required this.source,
    required this.name,
    required this.artists,
    this.album = '',
    this.coverURL = '',
    this.duration = 0,
    this.fee = 0,
  });

  /// 收藏 / 播放队列使用的唯一键。
  String get key => '$source:$id';

  /// 「歌手 · 专辑」用于副标题
  String get subtitle {
    if (album.isEmpty) return artists;
    return artists.isEmpty ? album : '$artists · $album';
  }

  String get sourceName {
    switch (source) {
      case 'wy':
        return '网易云';
      case 'qq':
        return 'QQ 音乐';
      case 'kw':
        return '酷我';
      default:
        return source.isEmpty ? '音乐' : source;
    }
  }

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: (json['id'] ?? json['songId'] ?? '').toString(),
      source: (json['source'] as String?) ??
          (json['_source'] as String?) ??
          '',
      name: (json['name'] as String?) ?? '',
      artists: (json['artists'] as String?) ?? '',
      album: (json['album'] as String?) ?? '',
      coverURL: (json['coverURL'] as String?) ?? '',
      duration: (json['duration'] as num?)?.toDouble() ?? 0,
      fee: (json['fee'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'name': name,
        'artists': artists,
        'album': album,
        'coverURL': coverURL,
        'duration': duration,
        'fee': fee,
      };
}

/// 播放地址。拿到后直接交给播放器。
class PlayInfo {
  final String url;
  final String format;
  final int bitrate;
  final String level;
  final int size;

  /// 部分 CDN（酷我 / QQ）需要 Referer / UA，随请求头一起交给播放器。
  final Map<String, String> headers;

  const PlayInfo({
    required this.url,
    required this.format,
    required this.bitrate,
    required this.level,
    required this.size,
    this.headers = const {},
  });

  factory PlayInfo.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    return PlayInfo(
      url: (json['url'] as String?) ?? '',
      format: (json['format'] as String?) ?? 'mp3',
      bitrate: (json['bitrate'] as num?)?.toInt() ?? 0,
      level: (json['level'] as String?) ?? 'standard',
      size: (json['size'] as num?)?.toInt() ?? 0,
      headers: rawHeaders is Map
          ? rawHeaders.map((k, v) => MapEntry('$k', '$v'))
          : const {},
    );
  }

  /// 「320kbps MP3」
  String get qualityLabel {
    final kbps = bitrate ~/ 1000;
    return kbps > 0 ? '$kbps kbps ${format.toUpperCase()}' : format.toUpperCase();
  }
}

/// 搜索响应（保留兼容）。
class SearchResult {
  final List<Track> songs;
  const SearchResult(this.songs);
}
