/// 与自建音源服务通信。
///
/// 端点约定来自服务端 CONTRACT.md：
///   GET /api/search?q=&type=songs&limit=&offset=   需要 Authorization
///   GET /api/play/<id>?quality=                    需要 Authorization
///   GET /api/cover/<id>                            不需要 Authorization
///   GET /api/health                                不需要 Authorization
library;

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
  MusicApi({required this.baseUrl, required this.token});

  final String baseUrl;
  final String token;

  final http.Client _client = http.Client();

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  /// 健康检查。成功返回音源数量，失败抛异常。
  /// 用于设置页的「测试连接」按钮。
  Future<List<String>> health() async {
    try {
      final resp = await _client
          .get(_uri('/api/health'))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        throw ApiException('服务器返回 ${resp.statusCode}', resp.statusCode);
      }
      final data = jsonDecode(utf8.decode(resp.bodyBytes))
          as Map<String, dynamic>;
      if (data['ok'] != true) throw ApiException('服务未就绪');
      final sources = (data['sources'] as List?) ?? [];
      return sources
          .whereType<Map>()
          .map((e) => (e['name'] as String?) ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    } on SocketException {
      throw ApiException('连不上服务器，检查地址和网络');
    } on FormatException {
      throw ApiException('服务器返回的不是合法 JSON');
    }
  }

  /// 搜索。后端只实现了 songs，专辑/歌手/歌单返回空。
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

      final data =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final rows = (data['songs'] as List?) ?? [];
      return rows
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
    } on SocketException {
      throw ApiException('网络连接失败');
    } on http.ClientException catch (e) {
      throw ApiException('请求失败：${e.message}');
    }
  }

  /// 取播放地址。返回的 url 是上游 CDN 直链，客户端直接用。
  ///
  /// quality: standard / higher / exhigh / lossless / hires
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

      final data =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final info = PlayInfo.fromJson(data);
      if (info.url.isEmpty) throw ApiException('服务器未返回播放地址');
      return info;
    } on SocketException {
      throw ApiException('网络连接失败');
    } on http.ClientException catch (e) {
      throw ApiException('请求失败：${e.message}');
    }
  }

  /// 封面完整 URL。后端返回的是相对路径，这里补上服务器前缀。
  String coverUrl(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw;
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return '$base$raw';
  }

  void dispose() => _client.close();
}
