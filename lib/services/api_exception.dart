enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  notFound,
  validation,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException(
    this.type, {
    required this.message,
    this.statusCode,
    this.errors,
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final List<dynamic>? errors;

  factory ApiException.network(String message) {
    return ApiException(ApiErrorType.network, message: message);
  }

  factory ApiException.fromStatus(
    int statusCode,
    String message, {
    List<dynamic>? errors,
  }) {
    final type = switch (statusCode) {
      400 => ApiErrorType.validation,
      401 => ApiErrorType.unauthorized,
      404 => ApiErrorType.notFound,
      408 => ApiErrorType.timeout,
      >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
    return ApiException(
      type,
      message: message,
      statusCode: statusCode,
      errors: errors,
    );
  }

  @override
  String toString() =>
      'ApiException(type: $type, status: $statusCode, message: $message)';
}
