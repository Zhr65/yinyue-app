/// 网易云音乐：客户端直连（weapi / eapi），支持扫码登录。
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../crypto.dart';
import '../errors.dart';
import '../http.dart';
import '../models.dart';
import 'source.dart';

class NeteaseSource extends MusicSource {
  static const _cookiesKey = 'src_wy_cookies';
  static const _nickKey = 'src_wy_nickname';

  final SimpleHttp _http = SimpleHttp();
  final CookieJar _jar = CookieJar();
  String? _nickname;

  @override
  String get code => 'wy';

  @override
  String get name => '网易云音乐';

  @override
  bool get isLoggedIn => (_jar.cookies['MUSIC_U'] ?? '').isNotEmpty;

  @override
  String? get nickname => _nickname;

  @override
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cookiesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map;
        _jar.cookies
          ..clear()
          ..addAll(map.map((k, v) => MapEntry('$k', '$v')));
      } catch (_) {}
    }
    _nickname = prefs.getString(_nickKey);
    notifyListeners();
  }

  Map<String, String> get _headers => {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36',
        'Referer': 'https://music.163.com/',
        'Cookie': 'os=pc; appver=8.10.50${_jar.header.isEmpty ? '' : '; ${_jar.header}'}',
      };

  Future<Map<String, dynamic>> _weapi(
      String path, Map<String, dynamic> payload) async {
    final enc = weapiEncrypt(payload);
    final resp = await _http.request(
      'POST',
      Uri.parse('https://music.163.com$path'),
      headers: {
        ..._headers,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: formEncode(enc),
      jar: _jar,
      followRedirects: true,
    );
    if (resp.statusCode != 200) {
      throw ApiException('网易云请求失败（${resp.statusCode}）', resp.statusCode);
    }
    try {
      return resp.json as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('网易云返回数据异常');
    }
  }

  Future<Map<String, dynamic>> _eapi(
      String path, Map<String, dynamic> payload) async {
    final params = eapiEncrypt(path, payload);
    final resp = await _http.request(
      'POST',
      Uri.parse('https://music.163.com/eapi${path.replaceFirst('/api', '')}'),
      headers: {
        ..._headers,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: formEncode({'params': params}),
      jar: _jar,
      followRedirects: true,
    );
    if (resp.statusCode != 200) {
      throw ApiException('网易云请求失败（${resp.statusCode}）', resp.statusCode);
    }
    try {
      return resp.json as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('网易云返回数据异常');
    }
  }

  @override
  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final json = await _weapi('/weapi/search/get', {
      's': keyword,
      'type': 1,
      'limit': limit,
      'offset': 0,
      'total': true,
    });
    final songs = (json['result']?['songs'] as List?) ?? const [];
    final out = <Track>[];
    for (final raw in songs) {
      if (raw is! Map) continue;
      final song = Map<String, dynamic>.from(raw);
      final artists = ((song['ar'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => '${e['name'] ?? ''}')
          .where((e) => e.isNotEmpty)
          .join(' / ');
      final album = song['al'] is Map ? (song['al']['name'] ?? '') : '';
      final cover = song['al'] is Map ? (song['al']['picUrl'] ?? '') : '';
      final id = song['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      out.add(Track(
        id: id,
        source: 'wy',
        name: '${song['name'] ?? ''}',
        artists: artists,
        album: '$album',
        coverURL: cover.toString().isEmpty ? '' : '$cover?param=320y320',
        duration: ((song['dt'] as num?) ?? 0).toDouble() / 1000,
        fee: (song['fee'] as num?)?.toInt() ?? 0,
      ));
    }
    return out;
  }

  @override
  Future<PlayInfo> play(Track track, {String quality = 'exhigh'}) async {
    final id = int.tryParse(track.id);
    if (id == null) throw const ApiException('无效的网易云歌曲 ID');
    final brs = switch (quality) {
      'lossless' || 'flac' => [999000, 320000, 192000, 128000],
      'exhigh' || '320k' => [320000, 192000, 128000],
      'higher' => [192000, 128000],
      _ => [128000, 320000],
    };
    Object? lastError;
    for (final br in brs) {
      try {
        final json = await _weapi('/weapi/song/enhance/player/url', {
          'ids': '[$id]',
          'br': br,
        });
        final rows = (json['data'] as List?) ?? const [];
        if (rows.isEmpty) continue;
        final row = Map<String, dynamic>.from(rows.first as Map);
        final url = (row['url'] as String?) ?? '';
        if (url.isEmpty) continue;
        final actualBr = (row['br'] as num?)?.toInt() ?? br;
        final type = '${row['type'] ?? 'mp3'}'.toLowerCase();
        return PlayInfo(
          url: url,
          format: type.isEmpty ? 'mp3' : type,
          bitrate: actualBr,
          level: quality,
          size: (row['size'] as num?)?.toInt() ?? 0,
          headers: const {},
        );
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError is ApiException) throw lastError;
    throw const ApiException('网易云没有可用的播放地址（可能需要登录或会员）');
  }

  @override
  Future<String?> lyrics(Track track) async {
    final id = int.tryParse(track.id);
    if (id == null) return null;
    try {
      final json = await _weapi('/weapi/song/lyric', {
        'id': id,
        'lv': -1,
        'kv': -1,
        'tv': -1,
      });
      final lrc = json['lrc'];
      if (lrc is Map) return lrc['lyric'] as String?;
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<QrLogin?> createQr() async {
    final json = await _eapi('/api/login/qrcode/unikey', {'type': 3});
    final key = json['unikey'] as String?;
    if (json['code'] != 200 || key == null || key.isEmpty) {
      throw const ApiException('获取网易云登录二维码失败');
    }
    return QrLogin(
      data: 'https://music.163.com/login?codekey=$key',
      session: key,
    );
  }

  @override
  Future<QrPoll> pollQr(QrLogin qr) async {
    final key = qr.session as String?;
    if (key == null) return const QrPoll(QrState.expired, '二维码已失效');
    try {
      final json = await _eapi('/api/login/qrcode/client/login', {
        'key': key,
        'type': 3,
      });
      final code = (json['code'] as num?)?.toInt() ?? -1;
      switch (code) {
        case 800:
          return const QrPoll(QrState.expired, '二维码已失效');
        case 801:
          return const QrPoll(QrState.waiting, '等待扫码');
        case 802:
          return const QrPoll(QrState.scanned, '已扫码，请在手机上确认');
        case 803:
          // 有些版本只返回 cookie 字段而不下发 Set-Cookie。
          final cookie = json['cookie'] as String?;
          if (cookie != null && cookie.isNotEmpty) {
            for (final part in cookie.split(';')) {
              final trimmed = part.trim();
              if (trimmed.contains('=')) _jar.absorb([trimmed]);
            }
          }
          final profile = json['profile'];
          _nickname = (json['nickname'] as String?) ??
              (profile is Map ? profile['nickname'] as String? : null) ??
              _nickname ??
              '网易云用户';
          await _persist();
          notifyListeners();
          return QrPoll(QrState.confirmed, '登录成功', nickname: _nickname);
        default:
          return QrPoll(QrState.waiting, '等待扫码（$code）');
      }
    } catch (e) {
      return const QrPoll(QrState.waiting, '网络波动，继续等待');
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cookiesKey, jsonEncode(_jar.toJson()));
    if (_nickname != null) await prefs.setString(_nickKey, _nickname!);
  }

  @override
  Future<void> logout() async {
    _jar.cookies.clear();
    _nickname = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cookiesKey);
    await prefs.remove(_nickKey);
    notifyListeners();
  }
}
