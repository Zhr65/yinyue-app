/// 统一异常类型，UI 通过 `e is ApiException` 显示可读错误。
library;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}
