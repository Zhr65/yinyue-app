/// 客户端内置音源接口与二维码登录模型。
library;

import 'package:flutter/foundation.dart';

import '../models.dart';

enum QrState { waiting, scanned, confirmed, expired, error }

class QrLogin {
  /// 二维码内容（网易云生成二维码用）。
  final String? data;

  /// 二维码图片字节（QQ 的 ptqrshow 直接返回 PNG）。
  final Uint8List? imageBytes;

  /// 各平台自己的会话数据（如 unikey / qrsig）。
  final Object? session;

  const QrLogin({this.data, this.imageBytes, this.session});
}

class QrPoll {
  final QrState state;
  final String message;
  final String? nickname;

  const QrPoll(this.state, this.message, {this.nickname});
}

abstract class MusicSource extends ChangeNotifier {
  String get code;
  String get name;

  bool get isLoggedIn;
  String? get nickname;

  /// 酷我这类无需登录即可完整播放的音源返回 false。
  bool get supportsLogin => true;

  /// 从本地恢复登录态。
  Future<void> restore();

  /// 生成登录二维码；不支持扫码登录时返回 null。
  Future<QrLogin?> createQr();

  /// 轮询扫码状态；确认成功时内部完成登录态保存。
  Future<QrPoll> pollQr(QrLogin qr);

  Future<void> logout();

  Future<List<Track>> search(String keyword, {int limit = 30});

  Future<PlayInfo> play(Track track, {String quality = 'exhigh'});

  Future<String?> lyrics(Track track);
}
