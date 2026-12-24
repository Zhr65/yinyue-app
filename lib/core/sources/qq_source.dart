/// QQ 音乐：客户端直连 search_for_qq_cp / musicu vkey，支持 QQ 扫码登录。
///
/// 登录流程移植自 Coda `QQMusicAuth.swift`（ptqrshow → ptqrlogin → check_sig →
/// graph.qq.com oauth2 → musicu QQConnectLogin）。
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../errors.dart';
import '../http.dart';
import '../models.dart';
import 'source.dart';

class QqSource extends MusicSource {
  static const _cookiesKey = 'src_qq_cookies';
  static const _nickKey = 'src_qq_nickname';
  static const _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

  final SimpleHttp _http = SimpleHttp();
  final CookieJar _jar = CookieJar();
  String? _nickname;
  String _qrSig = '';

  @override
  String get code => 'qq';

  @override
  String get name => 'QQ 音乐';

  String get _loginKey => _jar.cookies['qm_keyst'] ??
      _jar.cookies['qqmusic_key'] ??
      _jar.cookies['music_key'] ??
      _jar.cookies['musickey'] ??
      '';

  String get _uin {
    for (final key in ['uin', 'p_uin', 'pt2gguin', 'qqmusic_uin']) {
      final raw = _jar.cookies[key] ?? '';
      final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty && int.tryParse(digits) != 0) return digits;
    }
    return '0';
  }

  @override
  bool get isLoggedIn => _loginKey.isNotEmpty && _uin != '0';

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

  Map<String, String> get _cookieHeaders => {
        'Cookie': _jar.header.isEmpty ? 'uin=0; qqmusic_fromtag=66' : _jar.header,
      };

  @override
  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final uri = Uri.https('c.y.qq.com', '/soso/fcgi-bin/search_for_qq_cp', {
      'format': 'json',
      'inCharset': 'utf8',
      'outCharset': 'utf-8',
      'notice': '0',
      'platform': 'yqq.json',
      'needNewCode': '0',
      'w': keyword,
      'p': '1',
      'n': '$limit',
      't': '0',
      'remoteplace': 'txt.yqq.song',
    });
    final resp = await _http.request('GET', uri, headers: {
      'User-Agent': 'Mozilla/5.0',
      'Referer': 'https://y.qq.com/',
    });
    if (resp.statusCode != 200) {
      throw ApiException('QQ 音乐搜索失败（${resp.statusCode}）', resp.statusCode);
    }
    final json = resp.json as Map<String, dynamic>;
    final list = (json['data']?['song']?['list'] as List?) ?? const [];
    final out = <Track>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final s = Map<String, dynamic>.from(raw);
      final mid = (s['songmid'] ?? '').toString();
      if (mid.isEmpty) continue;
      final singers = ((s['singer'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => '${e['name'] ?? ''}')
          .where((e) => e.isNotEmpty)
          .join(' / ');
      final albumMid = '${s['albummid'] ?? ''}';
      final cover = albumMid.isEmpty
          ? ''
          : 'https://y.qq.com/music/photo_new/T002R300x300M000$albumMid.jpg';
      final pay = s['pay'];
      final fee = (s['fee'] as num?)?.toInt() ??
          (pay is Map ? ((pay['payplay'] as num?)?.toInt() ?? 0) : 0);
      out.add(Track(
        id: mid,
        source: 'qq',
        name: '${s['songname'] ?? s['name'] ?? ''}',
        artists: singers,
        album: '${s['albumname'] ?? ''}',
        coverURL: cover,
        duration: ((s['interval'] as num?) ?? 0).toDouble(),
        fee: fee,
      ));
    }
    return out;
  }

  @override
  Future<PlayInfo> play(Track track, {String quality = 'exhigh'}) async {
    final mid = track.id;
    final brs = switch (quality) {
      'lossless' || 'flac' || 'flac24bit' => ['F000', 'M800', 'M500', 'C400', 'RS02'],
      'exhigh' || '320k' => ['M800', 'M500', 'C400', 'RS02'],
      'higher' || '192k' => ['M500', 'C400', 'RS02'],
      _ => ['M500', 'C400', 'RS02'],
    };
    final loggedIn = isLoggedIn;
    final guid = '${10000 + Random().nextInt(90000)}';
    final uin = _uin;
    final loginKey = _loginKey;

    for (final br in brs) {
      final ext = br.startsWith('F') ? 'flac' : (br.startsWith('C') ? 'm4a' : 'mp3');
      final filenames = ['$br$mid.$ext', '$br$mid$mid.$ext'];
      final payload = {
        'comm': {
          'uin': int.tryParse(uin) ?? 0,
          'format': 'json',
          'ct': loginKey.isEmpty ? 24 : 19,
          'cv': 0,
          'g_tk': 5381,
          if (loginKey.isNotEmpty) 'authst': loginKey,
        },
        'req': {
          'module': 'CDN.SrfCdnDispatchServer',
          'method': 'GetCdnDispatch',
          'param': {'guid': guid, 'calltype': 0, 'userip': ''},
        },
        'req_0': {
          'module': 'vkey.GetVkeyServer',
          'method': 'CgiGetVkey',
          'param': {
            'filename': filenames,
            'guid': guid,
            'songmid': List.filled(filenames.length, mid),
            'songtype': List.filled(filenames.length, 0),
            'uin': uin,
            'loginflag': loggedIn ? 1 : 0,
            'platform': '20',
          },
        },
      };
      final resp = await _http.request(
        'POST',
        Uri.parse('https://u.y.qq.com/cgi-bin/musicu.fcg'),
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': _ua,
          'Referer': 'https://y.qq.com/',
          'Origin': 'https://y.qq.com',
          ..._cookieHeaders,
        },
        body: jsonEncode(payload),
      );
      if (resp.statusCode != 200) continue;
      Map<String, dynamic> json;
      try {
        json = resp.json as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final req0 = json['req_0'];
      if (req0 is! Map) continue;
      final data = req0['data'];
      if (data is! Map) continue;
      final infos = (data['midurlinfo'] as List?) ?? const [];
      for (final rawInfo in infos) {
        if (rawInfo is! Map) continue;
        final purl = (rawInfo['purl'] as String?) ?? '';
        if (purl.isEmpty) continue;
        var url = purl;
        if (!purl.startsWith('http')) {
          final sips = (data['sip'] as List?) ?? const [];
          final base = sips.isNotEmpty ? '${sips.first}' : 'https://isure.stream.qqmusic.qq.com/';
          url = base.endsWith('/') ? '$base$purl' : '$base/$purl';
        }
        return PlayInfo(
          url: url,
          format: ext,
          bitrate: br.startsWith('F')
              ? 999000
              : (br.startsWith('M8') ? 320000 : 128000),
          level: quality,
          size: 0,
          headers: {
            'Referer': 'https://y.qq.com/',
            'User-Agent': _ua,
          },
        );
      }
    }
    throw ApiException(
      isLoggedIn ? 'QQ 音乐没有返回播放地址（可能需要会员）' : '该歌曲需要登录 QQ 音乐（或为试听曲）',
    );
  }

  @override
  Future<String?> lyrics(Track track) async {
    try {
      final uri = Uri.https('c.y.qq.com', '/lyric/fcgi-bin/fcg_query_lyric_new.fcg', {
        'songmid': track.id,
        'format': 'json',
        'nobase64': '1',
        'g_tk': '5381',
      });
      final resp = await _http.request('GET', uri, headers: {
        'User-Agent': 'Mozilla/5.0',
        'Referer': 'https://y.qq.com/',
      });
      if (resp.statusCode != 200) return null;
      final json = resp.json as Map<String, dynamic>;
      final lyric = json['lyric'];
      return lyric is String && lyric.trim().isNotEmpty ? lyric : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<QrLogin?> createQr() async {
    _jar.cookies.clear();
    _qrSig = '';
    // 先拿 pt_login_sig，ptqrlogin 需要回传。
    final xlogin = Uri.https('xui.ptlogin2.qq.com', '/cgi-bin/xlogin', {
      'appid': '716027609',
      'daid': '383',
      'style': '33',
      'login_text': '登录',
      'hide_title_bar': '1',
      'hide_border': '1',
      'target': 'self',
      's_url': 'https://graph.qq.com/oauth2.0/login_jump',
      'pt_3rd_aid': '100497308',
      'theme': '2',
      'verify_theme': '',
    });
    await _http.request('GET', xlogin, headers: {
      'User-Agent': _ua,
    }, jar: _jar);

    final t = (DateTime.now().microsecondsSinceEpoch / 1000000).toStringAsFixed(6);
    final qrUri = Uri.https('ssl.ptlogin2.qq.com', '/ptqrshow', {
      'appid': '716027609',
      'e': '2',
      'l': 'M',
      's': '3',
      'd': '72',
      'v': '4',
      't': t,
      'daid': '383',
      'pt_3rd_aid': '100497308',
    });
    final resp = await _http.request('GET', qrUri, headers: {
      'User-Agent': _ua,
      'Referer': 'https://xui.ptlogin2.qq.com/',
    }, jar: _jar);
    _qrSig = _jar.cookies['qrsig'] ?? '';
    if (resp.statusCode != 200 || _qrSig.isEmpty) {
      throw const ApiException('获取 QQ 二维码失败');
    }
    return QrLogin(imageBytes: Uint8List.fromList(resp.bodyBytes));
  }

  @override
  Future<QrPoll> pollQr(QrLogin qr) async {
    if (_qrSig.isEmpty) return const QrPoll(QrState.expired, '二维码已失效');
    final uri = Uri.https('ssl.ptlogin2.qq.com', '/ptqrlogin', {
      'u1': 'https://graph.qq.com/oauth2.0/login_jump',
      'ptqrtoken': '${_hash33(_qrSig)}',
      'ptredirect': '0',
      'h': '1',
      't': '1',
      'g': '1',
      'from_ui': '1',
      'ptlang': '2052',
      'action': '0-0-${DateTime.now().millisecondsSinceEpoch}',
      'js_ver': '22080914',
      'js_type': '1',
      'login_sig': _jar.cookies['pt_login_sig'] ?? '',
      'pt_uistyle': '40',
      'aid': '716027609',
      'daid': '383',
      'pt_3rd_aid': '100497308',
      'o1vId': '49283d5cbb01a744d46314da4608d929',
    });
    final cookie = StringBuffer('qrsig=$_qrSig');
    final sig = _jar.cookies['pt_login_sig'];
    if (sig != null && sig.isNotEmpty) cookie.write('; pt_login_sig=$sig');
    final resp = await _http.request('GET', uri, headers: {
      'User-Agent': _ua,
      'Referer': 'https://xui.ptlogin2.qq.com/',
      'Cookie': cookie.toString(),
    }, jar: _jar);
    final parsed = _parsePtui(resp.text);
    if (parsed == null) {
      return const QrPoll(QrState.waiting, 'QQ 登录接口异常，继续等待');
    }
    switch (parsed.code) {
      case '0':
        final url = parsed.url;
        if (url == null) {
          return const QrPoll(QrState.error, '登录成功但未拿到授权地址');
        }
        try {
          await _completeOAuth(url);
          _nickname = parsed.nickname.isNotEmpty ? parsed.nickname : 'QQ 音乐用户';
          await _persist();
          notifyListeners();
          return QrPoll(QrState.confirmed, '登录成功', nickname: _nickname);
        } catch (e) {
          return QrPoll(QrState.error, e is ApiException ? e.message : 'QQ 授权失败：$e');
        }
      case '65':
      case '68':
        return const QrPoll(QrState.expired, '二维码已失效');
      case '67':
        return const QrPoll(QrState.scanned, '已扫码，请在手机上确认');
      case '66':
        return const QrPoll(QrState.waiting, '等待扫码');
      default:
        return QrPoll(QrState.waiting, '等待扫码（${parsed.code}）');
    }
  }

  Future<void> _completeOAuth(String redirectUrl) async {
    var current = redirectUrl;
    for (var i = 0; i < 6; i++) {
      final uri = Uri.parse(current);
      final resp = await _http.request('GET', uri, headers: {
        'User-Agent': _ua,
        'Referer': 'https://xui.ptlogin2.qq.com/',
        'Cookie': _jar.header,
      }, jar: _jar);
      if (resp.statusCode >= 400) {
        throw ApiException('QQ 登录会话建立失败（${resp.statusCode}）');
      }
      if (resp.statusCode >= 300 && resp.statusCode < 400 && resp.location != null) {
        current = uri.resolve(resp.location!).toString();
        continue;
      }
      break;
    }
    final graphKey = _jar.cookies['p_skey'] ?? _jar.cookies['skey'] ?? '';
    if (graphKey.isEmpty) {
      throw const ApiException('QQ 未返回授权会话，请重新扫码');
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final fields = <String, String>{
      'response_type': 'code',
      'client_id': '100497308',
      'redirect_uri':
          'https://y.qq.com/portal/wx_redirect.html?login_type=1&surl=https://y.qq.com/',
      'scope': 'all',
      'state': 'state',
      'switch': '',
      'from_ptlogin': '1',
      'src': '1',
      'update_auth': '1',
      'openapi': '80901010_1030',
      'g_tk': '${_hash5381(graphKey)}',
      'auth_time': '$nowMs',
      'ui': 'DFEC5395-9E69-4D3E-96A6-300BB770874D',
    };
    final authUri = Uri.parse('https://graph.qq.com/oauth2.0/authorize');
    final authResp = await _http.request(
      'POST',
      authUri,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'User-Agent': _ua,
        'Referer': 'https://graph.qq.com/',
        'Cookie': _jar.header,
      },
      body: formEncode(fields),
      jar: _jar,
    );
    if (authResp.statusCode < 300 || authResp.statusCode >= 400) {
      throw ApiException('QQ 授权未返回凭证（HTTP ${authResp.statusCode}）');
    }
    final loc = authResp.location;
    if (loc == null) throw const ApiException('QQ 授权跳转缺失');
    final callback = authUri.resolve(loc);
    final code = callback.queryParameters['code'] ?? '';
    if (code.isEmpty) throw const ApiException('QQ 授权 code 缺失');

    final loginUri = Uri.parse('https://u.y.qq.com/cgi-bin/musicu.fcg');
    final body = <String, dynamic>{
      'comm': {'g_tk': 5381, 'platform': 'yqq', 'ct': 24, 'cv': 0},
      'req': {
        'module': 'QQConnectLogin.LoginServer',
        'method': 'QQLogin',
        'param': {'code': code},
      },
    };
    final loginResp = await _http.request(
      'POST',
      loginUri,
      headers: {
        'Content-Type': 'application/json',
        'User-Agent': _ua,
        'Referer': 'https://y.qq.com/',
        'Cookie': _jar.header,
      },
      body: jsonEncode(body),
      jar: _jar,
    );
    if (loginResp.statusCode < 200 || loginResp.statusCode >= 300) {
      throw ApiException('QQ 音乐登录失败（${loginResp.statusCode}）');
    }
    final json = loginResp.json as Map<String, dynamic>;
    final topCode = (json['code'] as num?)?.toInt() ?? 0;
    final req = json['req'];
    final reqCode = req is Map ? ((req['code'] as num?)?.toInt() ?? 0) : 0;
    if (topCode != 0 || reqCode != 0) {
      throw ApiException('QQ 音乐拒绝登录（$topCode / $reqCode）');
    }
    final data = req is Map ? req['data'] : null;
    if (data is! Map) throw const ApiException('QQ 音乐未返回登录凭证');
    final musicKey = (data['musickey'] ?? '').toString();
    if (musicKey.isNotEmpty) {
      _jar.cookies['musickey'] = musicKey;
      _jar.cookies['qm_keyst'] = musicKey;
      _jar.cookies['qqmusic_key'] = musicKey;
    }
    final strMusicId = (data['str_musicid'] ?? '').toString();
    if (strMusicId.isNotEmpty) {
      _jar.cookies['str_musicid'] = strMusicId;
      _jar.cookies['uin'] = strMusicId;
    } else if (data['musicid'] != null) {
      _jar.cookies['uin'] = '${data['musicid']}';
    }
    for (final key in [
      'encryptUin',
      'openid',
      'unionid',
      'refresh_token',
      'refresh_key',
      'musickeyCreateTime',
      'keyExpiresIn',
      'loginType',
    ]) {
      final value = data[key];
      if (value != null && '$value'.isNotEmpty) _jar.cookies[key] = '$value';
    }
    if (_jar.cookies['qm_keyst'] == null || _jar.cookies['qm_keyst']!.isEmpty) {
      throw const ApiException('QQ 已授权但未取得音乐凭证');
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
    _qrSig = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cookiesKey);
    await prefs.remove(_nickKey);
    notifyListeners();
  }

  static ({String code, String? url, String nickname})? _parsePtui(String text) {
    final open = text.indexOf('(');
    final close = text.lastIndexOf(')');
    if (open < 0 || close <= open) return null;
    final inner = text.substring(open + 1, close);
    final re = RegExp(r"\x27((?:\\.|[^\x27\\])*)\x27|\x22((?:\\.|[^\x22\\])*)\x22");
    final parts = <String>[];
    for (final m in re.allMatches(inner)) {
      var s = m.group(1) ?? m.group(2) ?? '';
      s = s
          .replaceAll(r"\'", "'")
          .replaceAll(r'\"', '"')
          .replaceAll(r'\\', '\\');
      parts.add(s);
    }
    if (parts.length < 5) return null;
    String? url;
    for (final p in parts.skip(1)) {
      if (p.startsWith('https://') || p.startsWith('http://')) {
        url = p;
        break;
      }
    }
    return (code: parts[0], url: url, nickname: parts.last);
  }

  static int _toInt32(num x) {
    if (x.isNaN || x.isInfinite) return 0;
    final d = x.truncateToDouble();
    const two32 = 4294967296.0;
    var r = d % two32;
    if (r < 0) r += two32;
    if (r >= 2147483648.0) r -= two32;
    return r.toInt();
  }

  static int _hash33(String t) {
    double e = 0;
    for (final unit in t.codeUnits) {
      final i = _toInt32(e);
      final shifted = _toInt32(i * 32);
      e = e + shifted + unit;
    }
    return _toInt32(e) & 0x7fffffff;
  }

  static int _hash5381(String t) {
    double e = 5381;
    for (final unit in t.codeUnits) {
      final i = _toInt32(e);
      final shifted = _toInt32(i * 32);
      e = e + shifted + unit;
    }
    return _toInt32(e) & 0x7fffffff;
  }
}
