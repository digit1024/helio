import 'package:dio/dio.dart';

Dio buildDio(String baseUrl, String? token) {
  final d = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/json'},
    ),
  );
  d.interceptors.add(
    InterceptorsWrapper(
      onRequest: (o, h) {
        if (token != null && token.isNotEmpty) {
          o.headers['Authorization'] = 'Bearer $token';
        }
        h.next(o);
      },
    ),
  );
  return d;
}

String describeError(DioException e) {
  final d = e.response?.data;
  if (d is Map && d['error'] is Map && (d['error']['message'] is String)) {
    return d['error']['message'] as String;
  }
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Server timed out — is it running/reachable?';
    case DioExceptionType.connectionError:
      return 'Cannot reach server (network / URL)';
    default:
      return e.message ?? 'Request failed';
  }
}
