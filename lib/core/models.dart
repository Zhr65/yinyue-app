/// 数据模型。字段名与后端 CONTRACT.md 严格对应。
library;

/// 一首歌。后端返回的 id 是稳定的正整数。
class Track {
  final int id;
  final String name;
  final String artists;
  final String album;
  final String coverURL;
  final double duration;   // 秒。后端常返回 0，由播放器自己算
  final int fee;
  final String source;     // 调试用：来自哪个源

  const Track({
    required this.id,
    required this.name,
    required this.artists,
    this.album = '',
    this.coverURL = '',
    this.duration = 0,
    this.fee = 0,
    this.source = '',
  });

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      artists: (json['artists'] as String?) ?? '',
      album: (json['album'] as String?) ?? '',
      coverURL: (json['coverURL'] as String?) ?? '',
      duration: (json['duration'] as num?)?.toDouble() ?? 0,
      fee: (json['fee'] as num?)?.toInt() ?? 0,
      source: (json['_source'] as String?) ?? '',
    );
  }

  /// 「歌手 · 专辑」用于副标题
  String get subtitle {
    if (album.isEmpty) return artists;
    return artists.isEmpty ? album : '$artists · $album';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'artists': artists,
        'album': album,
        'coverURL': coverURL,
        'duration': duration,
        'fee': fee,
        '_source': source,
      };
}

/// 播放地址。拿到后直接交给播放器，**不要再经过服务器**。
class PlayInfo {
  final String url;
  final String format;
  final int bitrate;
  final String level;
  final int size;

  const PlayInfo({
    required this.url,
    required this.format,
    required this.bitrate,
    required this.level,
    required this.size,
  });

  factory PlayInfo.fromJson(Map<String, dynamic> json) {
    return PlayInfo(
      url: (json['url'] as String?) ?? '',
      format: (json['format'] as String?) ?? 'mp3',
      bitrate: (json['bitrate'] as num?)?.toInt() ?? 0,
      level: (json['level'] as String?) ?? 'exhigh',
      size: (json['size'] as num?)?.toInt() ?? 0,
    );
  }

  /// 「320kbps MP3」
  String get qualityLabel {
    final kbps = bitrate ~/ 1000;
    return '$kbps kbps ${format.toUpperCase()}';
  }
}

/// 搜索响应
class SearchResult {
  final List<Track> songs;
  const SearchResult(this.songs);
}
