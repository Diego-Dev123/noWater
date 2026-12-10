import 'package:dio/dio.dart' hide ProgressCallback;

import '../domain/failures.dart';
import '../domain/ports.dart';
import '../domain/tiktok_link.dart';
import '../domain/video.dart';
import 'dio_errors.dart';

/// Adaptador para TikWM (https://www.tikwm.com), proveedor gratuito no oficial
/// que devuelve el archivo original sin marca de agua (`hdplay` / `play`).
class TikWmVideoSource implements VideoSource {
  TikWmVideoSource(this._dio);

  final Dio _dio;

  static const _base = 'https://www.tikwm.com';
  static const _maxAttempts = 3;

  @override
  Future<RemoteVideo> resolve(
    TikTokLink link,
    Cancellation cancellation, {
    bool hd = true,
  }) async {
    final token = cancelTokenFor(cancellation);

    // TikWM acepta enlaces cortos: se envían tal cual para ahorrar una
    // petición. Solo si falla se expanden y se reintenta.
    try {
      return await _query(link.uri, hd, token, cancellation);
    } on DownloadFailure catch (f) {
      if (!link.isShort || f.kind != FailureKind.unavailable) rethrow;
      final expanded = await _expand(link.uri, token);
      if (expanded == link.uri) rethrow;
      return _query(expanded, hd, token, cancellation);
    }
  }

  Future<RemoteVideo> _query(
    Uri url,
    bool hd,
    CancelToken token,
    Cancellation cancellation,
  ) async {
    for (var attempt = 1; ; attempt++) {
      final Response<dynamic> res;
      try {
        res = await _dio.post(
          '$_base/api/',
          data: {'url': url.toString(), 'hd': hd ? '1' : '0'},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.json,
            headers: {'User-Agent': userAgent},
          ),
          cancelToken: token,
        );
      } on DioException catch (e) {
        throw mapDioError(e);
      }

      final body = res.data;
      if (body is! Map) {
        throw const DownloadFailure(
          FailureKind.provider,
          'Respuesta inesperada del proveedor.',
        );
      }
      final msg = '${body['msg'] ?? ''}';
      // Límite gratuito: 1 petición por segundo.
      if (body['code'] != 0 &&
          msg.toLowerCase().contains('limit') &&
          attempt < _maxAttempts) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        if (cancellation.isCancelled) {
          throw const DownloadFailure(
            FailureKind.cancelled,
            'Descarga cancelada.',
          );
        }
        continue;
      }
      return parseResponse(body.cast<String, dynamic>(), hd: hd);
    }
  }

  /// Convierte la respuesta JSON de TikWM en un [RemoteVideo].
  static RemoteVideo parseResponse(Map<String, dynamic> body, {bool hd = true}) {
    final msg = '${body['msg'] ?? ''}';
    if (body['code'] != 0) {
      if (msg.toLowerCase().contains('limit')) {
        throw const DownloadFailure(
          FailureKind.provider,
          'El proveedor está saturado. Reintenta en unos segundos.',
        );
      }
      throw const DownloadFailure(
        FailureKind.unavailable,
        'No se pudo obtener el video: puede ser privado, haber sido '
        'eliminado o el enlace es incorrecto.',
      );
    }
    final data = body['data'];
    if (data is! Map) {
      throw const DownloadFailure(
        FailureKind.provider,
        'Respuesta inesperada del proveedor.',
      );
    }
    final images = data['images'];
    if (images is List && images.isNotEmpty) {
      throw const DownloadFailure(
        FailureKind.notAVideo,
        'La publicación es un carrusel de fotos, no un video.',
      );
    }

    final hdUrl = hd ? _absolute(data['hdplay']) : null;
    final sd = _absolute(data['play']);
    final url = hdUrl ?? sd;
    if (url == null) {
      throw const DownloadFailure(
        FailureKind.unavailable,
        'El proveedor no devolvió el archivo del video.',
      );
    }
    final size = hdUrl != null ? data['hd_size'] : data['size'];
    final musicInfo = data['music_info'];
    return RemoteVideo(
      id: '${data['id'] ?? DateTime.now().millisecondsSinceEpoch}',
      title: '${data['title'] ?? ''}'.trim(),
      downloadUrl: url,
      sizeBytes: size is int && size > 0 ? size : null,
      audioUrl: _absolute(data['music']) ??
          (musicInfo is Map ? _absolute(musicInfo['play']) : null),
      coverUrl: _absolute(data['cover']) ?? _absolute(data['origin_cover']),
    );
  }

  static Uri? _absolute(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    return uri.hasScheme ? uri : Uri.parse(_base).resolveUri(uri);
  }

  /// Expande vm.tiktok.com / vt.tiktok.com siguiendo la redirección.
  Future<Uri> _expand(Uri short, CancelToken token) async {
    try {
      final res = await _dio.getUri<void>(
        short,
        options: Options(
          followRedirects: false,
          validateStatus: (s) => s != null && s < 400,
          responseType: ResponseType.stream,
          headers: {'User-Agent': userAgent},
        ),
        cancelToken: token,
      );
      final location = res.headers.value('location');
      if (location != null && location.contains('/video/')) {
        final target = Uri.parse(location);
        return target.replace(query: '');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) throw mapDioError(e);
    }
    return short;
  }
}
