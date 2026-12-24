/// 酷我音乐：search.kuwo.cn / antiserver 直连，无需登录。
library;

import '../errors.dart';
import '../http.dart';
import '../models.dart';
import 'source.dart';

class KuwoSource extends MusicSource {
  final SimpleHttp _http = SimpleHttp();

  @override
  String get code => 'kw';

  @override
  String get name => '酷我音乐';

  @override
  bool get isLoggedIn => false;

  @override
  bool get supportsLogin => false;

  @override
  String? get nickname => null;

  @override
  Future<void> restore() async {
    notifyListeners();
  }

  @override
  Future<QrLogin?> createQr() async => null;

  @override
  Future<QrPoll> pollQr(QrLogin qr) async =>
      const QrPoll(QrState.error, '酷我无需登录');

  @override
  Future<void> logout() async {}

  static String _field(String block, String name, [String fallback = '']) {
    final m = RegExp("'$name':'((?:\\\\.|[^'])*)'").firstMatch(block);
    if (m == null) return fallback;
    return m.group(1)!.replaceAll(r"\'", "'").replaceAll('&nbsp;', ' ');
  }

  @override
  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final uri = Uri.https('search.kuwo.cn', '/r.s', {
      'all': keyword,
      'ft': 'music',
      'rformat': 'json',
      'encoding': 'utf8',
      'pn': '0',
      'rn': '$limit',
    });
    final resp = await _http.request('GET', uri, headers: {
      'User-Agent': 'Mozilla/5.0',
      'Referer': 'http://www.kuwo.cn/',
    });
    if (resp.statusCode != 200) {
      throw ApiException('酷我搜索失败（${resp.statusCode}）', resp.statusCode);
    }
    final text = resp.text;
    final out = <Track>[];
    for (final part in text.split("{'AARTIST'").skip(1)) {
      final block = "{'AARTIST'$part";
      final rid = _field(block, 'MUSICRID');
      final id = rid.replaceFirst('MUSIC_', '');
      if (id.isEmpty) continue;
      final name = _field(block, 'SONGNAME');
      final artist = _field(block, 'ARTIST');
      final album = _field(block, 'ALBUM');
      final duration = int.tryParse(_field(block, 'DURATION')) ?? 0;
      out.add(Track(
        id: id,
        source: 'kw',
        name: name.isEmpty ? _field(block, 'NAME') : name,
        artists: artist,
        album: album,
        coverURL: '',
        duration: duration.toDouble(),
        fee: 0,
      ));
    }
    return out;
  }

  @override
  Future<PlayInfo> play(Track track, {String quality = 'exhigh'}) async {
    final id = track.id;
    final uri = Uri.https('antiserver.kuwo.cn', '/anti.s', {
      'type': 'convert_url3',
      'rid': 'MUSIC_$id',
      'format': 'mp3',
      'response': 'url',
    });
    final resp = await _http.request('GET', uri, headers: {
      'User-Agent': 'Mozilla/5.0',
      'Referer': 'https://www.kuwo.cn/',
    });
    if (resp.statusCode != 200) {
      throw ApiException('酷我获取播放地址失败（${resp.statusCode}）', resp.statusCode);
    }
    Map<String, dynamic> json;
    try {
      json = resp.json as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('酷我返回数据异常');
    }
    final url = (json['url'] as String?) ?? '';
    if (url.isEmpty || json['code'] != 200) {
      throw const ApiException('酷我没有返回播放地址');
    }
    return PlayInfo(
      url: url,
      format: 'mp3',
      bitrate: 128000,
      level: quality,
      size: 0,
      headers: {
        'Referer': 'https://www.kuwo.cn/',
        'User-Agent': 'Mozilla/5.0',
      },
    );
  }

  @override
  Future<String?> lyrics(Track track) async {
    try {
      final uri = Uri.https('m.kuwo.cn', '/newh5/singles/songinfoandlrc', {
        'musicId': track.id,
        'httpsStatus': '1',
        'reqId': 'req${DateTime.now().microsecondsSinceEpoch}',
      });
      final resp = await _http.request('GET', uri, headers: {
        'User-Agent': 'Mozilla/5.0',
        'Referer': 'https://www.kuwo.cn/',
      });
      if (resp.statusCode != 200) return null;
      final json = resp.json as Map<String, dynamic>;
      final list = (json['data']?['lrclist'] as List?) ?? const [];
      final buffer = StringBuffer();
      for (final raw in list) {
        if (raw is! Map) continue;
        final time = double.tryParse('${raw['time'] ?? '0'}') ?? 0;
        final text = '${raw['lineLyric'] ?? ''}'.trim();
        final min = time ~/ 60;
        final sec = time - min * 60;
        final mm = min.toString().padLeft(2, '0');
        final ss = sec.toStringAsFixed(2).padLeft(5, '0');
        buffer.writeln('[$mm:$ss]$text');
      }
      final result = buffer.toString();
      return result.isEmpty ? null : result;
    } catch (_) {
      return null;
    }
  }
}
