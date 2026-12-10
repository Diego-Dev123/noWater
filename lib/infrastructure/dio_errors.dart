import 'package:dio/dio.dart' hide ProgressCallback;

import '../domain/failures.dart';
import '../domain/ports.dart';

const userAgent =
    'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) '
    'Chrome/124.0 Mobile Safari/537.36';

CancelToken cancelTokenFor(Cancellation cancellation) {
  final token = CancelToken();
  cancellation.onCancel(() => token.cancel());
  return token;
}

DownloadFailure mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.cancel:
      return const DownloadFailure(FailureKind.cancelled, 'Descarga cancelada.');
    case DioExceptionType.connectionError:
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return const DownloadFailure(
        FailureKind.network,
        'Sin conexión o la red es inestable. Revisa tu internet.',
      );
    case DioExceptionType.badResponse:
      final code = e.response?.statusCode;
      if (code == 403 || code == 404 || code == 410) {
        return const DownloadFailure(
          FailureKind.unavailable,
          'El archivo del video ya no está disponible.',
        );
      }
      return DownloadFailure(
        FailureKind.provider,
        'El servidor respondió con un error ($code).',
      );
    default:
      return const DownloadFailure(
        FailureKind.network,
        'Error de conexión. Inténtalo de nuevo.',
      );
  }
}
