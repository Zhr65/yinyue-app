/// 轻量 HTTP 客户端：手动 Cookie、手动重定向，供各音源登录使用。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class HttpResp {
  final int statusCode;
  final Map<String, List<String>> headers;
  final List<int> bodyBytes;
  final List<String> setCookies;
  final String? location;

  HttpResp({
    required this.statusCode,
    required this.headers,
    required this.bodyBytes,
    required this.setCookies,
    this.location,
  });

  String get text => utf8.decode(bodyBytes, allowMalformed: true);

  dynamic get json {
    final raw = text;
    return jsonDecode(raw);
  }
}

class CookieJar {
  final Map<String, String> cookies;

  CookieJar([Map<String, String>? initial])
      : cookies = Map<String, String>.from(initial ?? const {});

  void absorb(Iterable<String> setCookies) {
    for (final raw in setCookies) {
      final first = raw.split(';').first.trim();
      final eq = first.indexOf('=');
      if (eq <= 0) continue;
      final name = first.substring(0, eq).trim();
      final value = first.substring(eq + 1).trim();
      if (name.isEmpty) continue;
      if (value.isEmpty || value == 'deleted') {
        cookies.remove(name);
      } else {
        cookies[name] = value;
      }
    }
  }

  String get header => cookies.entries
      .map((e) => '${e.key}=${e.value}')
      .join('; ');

  Map<String, String> toJson() => Map<String, String>.from(cookies);
}

class SimpleHttp {
  HttpClient? _client;

  HttpClient get _io => _client ??= (HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..idleTimeout = const Duration(seconds: 30));

  Future<HttpResp> request(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    String? body,
    List<int>? bodyBytes,
    List<String>? setCookieOverride,
    CookieJar? jar,
    bool followRedirects = false,
    int maxRedirects = 6,
  }) async {
    final req = await _io.openUrl(method, uri);
    req.followRedirects = followRedirects;
    req.maxRedirects = maxRedirects;
    req.persistentConnection = true;
    (headers ?? const {}).forEach((k, v) {
      req.headers.set(k, v);
    });
    if (body != null) {
      final bytes = utf8.encode(body);
      req.contentLength = bytes.length;
      req.add(bytes);
    } else if (bodyBytes != null) {
      req.contentLength = bodyBytes.length;
      req.add(bodyBytes);
    }
    final resp = await req.close();
    final bytes = <int>[];
    await for (final chunk in resp) {
      bytes.addAll(chunk);
    }
    final setCookies = resp.headers[HttpHeaders.setCookieHeader] ?? <String>[];
    if (jar != null) jar.absorb(setCookies);
    final headerMap = <String, List<String>>{};
    resp.headers.forEach((name, values) {
      headerMap[name] = List<String>.from(values);
    });
    return HttpResp(
      statusCode: resp.statusCode,
      headers: headerMap,
      bodyBytes: bytes,
      setCookies: setCookies,
      location: resp.headers.value(HttpHeaders.locationHeader),
    );
  }

  void close() => _client?.close(force: true);
}

String formEncode(Map<String, String> fields) {
  String enc(String s) => Uri.encodeComponent(s);
  return fields.entries
      .map((e) => '${enc(e.key)}=${enc(e.value)}')
      .join('&');
}
