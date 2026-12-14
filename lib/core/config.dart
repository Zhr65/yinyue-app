/// 应用配置：服务器地址和 token。
///
/// 这两个值在「设置」页可改，首次启动时用下面的默认值。
/// 想换服务器或换 token，改这里重新打包即可。
library;

class AppConfig {
  /// 你的服务地址。末尾不要加斜杠。
  static const String defaultServer = 'http://47.109.90.1:8001';

  /// 默认 token。发给朋友时可以每人改一个，也可以共用。
  static const String defaultToken = '24f1bd1d50e2e9a74c8463ac';

  /// 搜索一次返回多少条
  static const int searchLimit = 30;

  /// 网络超时（搜索要多源并行，比较慢）
  static const Duration searchTimeout = Duration(seconds: 60);
  static const Duration playTimeout = Duration(seconds: 90);
}
