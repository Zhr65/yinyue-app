/// 与自建音源服务通信。
///
/// 端点约定来自服务端 CONTRACT.md：
///   GET /api/search?q=&type=songs&limit=&offset=   需要 Authorization
///   GET /api/play/<id>?quality=                    需要 Authorization
///   GET /api/lyrics/<id>                           需要 Authorization
///   GET /api/cover/<id>                            不需要 Authorization
///   GET /api/health                                不需要 Authorization
///
/// 服务器地址和 token 可以在运行中修改（设置页保存后立即生效）。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class MusicApi {
  MusicApi({required String baseUrl, required String token})
      : _baseUrl = baseUrl,
        _token = token;

  String _baseUrl;
  String _token;

  String get baseUrl => _baseUrl;
  String get token => _token;

  /// 运行中更新服务器地址和 token，所有已持有本实例的调用方立即生效。
  void update({String? baseUrl, String? token}) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      _baseUrl = baseUrl.trim();
    }
    if (token != null && token.trim().isNotEmpty) {
      _token = token.trim();
    }
  }

  final http.Client _client = http.Client();

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_token',
        'Accept': 'application/json',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  String _text(http.Response resp) {
    try {
      return utf8.decode(resp.bodyBytes);
    } catch (_) {
      return resp.body;
    }
  }

  /// 健康检查。成功返回音源数量，失败抛异常。
  Future<List<String>> health() async {
    try {
      final resp = await _client
          .get(_uri('/api/health'))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        throw ApiException('服务器返回 ${resp.statusCode}', resp.statusCode);
      }
      final data = jsonDecode(_text(resp)) as Map<String, dynamic>;
      if (data['ok'] != true) throw ApiException('服务未就绪');
      final sources = (data['sources'] as List?) ?? [];
      return sources
          .whereType<Map>()
          .map((e) => (e['name'] as String?) ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    } on TimeoutException {
      throw ApiException('连接超时，检查服务器地址和网络');
    } on SocketException {
      throw ApiException('连不上服务器，检查地址和网络');
    } on FormatException {
      throw ApiException('服务器返回的不是合法 JSON');
    } on http.ClientException catch (e) {
      throw ApiException('连接失败：${e.message}');
    }
  }

  /// 搜索。后端只实现了 songs。
  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return [];

    try {
      final resp = await _client
          .get(
            _uri('/api/search', {
              'q': kw,
              'type': 'songs',
              'limit': '$limit',
              'offset': '0',
            }),
            headers: _headers,
          )
          .timeout(AppConfig.searchTimeout);

      if (resp.statusCode == 401) throw ApiException('访问令牌无效或被停用', 401);
      if (resp.statusCode == 403) throw ApiException('访问令牌无效', 403);
      if (resp.statusCode != 200) {
        throw ApiException('搜索失败（${resp.statusCode}）', resp.statusCode);
      }

      final data = jsonDecode(_text(resp)) as Map<String, dynamic>;
      final rows = (data['songs'] as List?) ?? [];
      return rows
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
    } on TimeoutException {
      throw ApiException('搜索超时，稍后重试');
    } on SocketException {
      throw ApiException('网络连接失败');
    } on FormatException {
      throw ApiException('服务器返回的数据格式异常');
    } on http.ClientException catch (e) {
      throw ApiException('请求失败：${e.message}');
    }
  }

  /// 取播放地址。返回的 url 是上游 CDN 直链，客户端直接用。
  Future<PlayInfo> play(int trackId, {String quality = 'exhigh'}) async {
    try {
      final resp = await _client
          .get(
            _uri('/api/play/$trackId', {'quality': quality}),
            headers: _headers,
          )
          .timeout(AppConfig.playTimeout);

      if (resp.statusCode == 404) {
        throw ApiException('这首歌暂时没有可用音源', 404);
      }
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        throw ApiException('访问令牌无效', resp.statusCode);
      }
      if (resp.statusCode != 200) {
        throw ApiException('获取播放地址失败（${resp.statusCode}）',
            resp.statusCode);
      }

      final data = jsonDecode(_text(resp)) as Map<String, dynamic>;
      final info = PlayInfo.fromJson(data);
      if (info.url.isEmpty) throw ApiException('服务器未返回播放地址');
      return info;
    } on TimeoutException {
      throw ApiException('获取播放地址超时');
    } on SocketException {
      throw ApiException('网络连接失败');
    } on FormatException {
      throw ApiException('服务器返回的数据格式异常');
    } on http.ClientException catch (e) {
      throw ApiException('请求失败：${e.message}');
    }
  }

  /// 取歌词（LRC 文本）。没有歌词时返回 null。
  Future<String?> lyrics(int trackId) async {
    try {
      final resp = await _client
          .get(_uri('/api/lyrics/$trackId'), headers: _headers)
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(_text(resp)) as Map<String, dynamic>;
      final lyric = data['lyric'];
      if (lyric is String && lyric.trim().isNotEmpty) return lyric;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 封面完整 URL。后端返回的是相对路径，这里补上服务器前缀。
  String coverUrl(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw;
    final base = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    return '$base$raw';
  }

  void dispose() => _client.close();
}
