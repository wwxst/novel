/// 统一数据错误与 UI 文案映射（纯 Dart）。
library;

enum DataErrorKind {
  network,
  notFound,
  parse,
  storage,
  conflict,
  unsupported,
  unauthorized,
  server,
  offline,
}

class DataError implements Exception {
  const DataError(this.kind, {this.message, this.cause});

  final DataErrorKind kind;
  final String? message;
  final Object? cause;

  String get userMessage => switch (kind) {
        DataErrorKind.network => '网络连接失败，请检查网络后重试',
        DataErrorKind.notFound => '内容不存在或已下架',
        DataErrorKind.parse => '数据格式异常，请稍后重试',
        DataErrorKind.storage => '本地存储异常，请重启应用后重试',
        DataErrorKind.conflict => '数据冲突，请刷新后重试',
        DataErrorKind.unsupported => '当前平台不支持该功能',
        DataErrorKind.unauthorized => '登录已失效，请重新登录',
        DataErrorKind.server => '服务暂时不可用，请稍后重试',
        DataErrorKind.offline => '当前处于离线状态，该内容尚未缓存',
      };

  @override
  String toString() =>
      'DataError(${kind.name}${message == null ? '' : ': $message'})';
}

/// 结果包装，避免 UI 层到处 try/catch。
sealed class Result<T> {
  const Result();
}

class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

class Err<T> extends Result<T> {
  const Err(this.error);
  final DataError error;
}

extension ResultX<T> on Result<T> {
  T? get valueOrNull => switch (this) {
        Ok<T>(:final value) => value,
        Err<T>() => null,
      };

  DataError? get errorOrNull => switch (this) {
        Ok<T>() => null,
        Err<T>(:final error) => error,
      };
}
