import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart' hide ProgressCallback;

import '../domain/failures.dart';
import '../domain/ports.dart';
import '../domain/video.dart';
import 'dio_errors.dart';

/// Descarga el archivo a una carpeta temporal propia de la app.
///
/// Optimización: si el servidor admite peticiones por rangos (HTTP 206) y el
/// archivo es grande, se descarga en [parts] trozos en paralelo y luego se
/// unen. Si no, se hace una descarga normal en una sola conexión.
///
/// Solo se conserva el último archivo (sin historial): la carpeta se vacía
/// antes de cada descarga y los archivos parciales se borran si falla.
class DioVideoDownloader implements VideoDownloader {
  DioVideoDownloader(
    this._dio,
    this._tempDir, {
    this.parts = 4,
    this.minParallelBytes = 1536 * 1024,
  });

  final Dio _dio;
  final Future<Directory> Function() _tempDir;
  final int parts;
  final int minParallelBytes;

  @override
  Future<String> download(
    RemoteVideo video, {
    required MediaFormat format,
    required ProgressCallback onProgress,
    required Cancellation cancellation,
  }) async {
    final audio = format == MediaFormat.audio;
    final url = audio ? video.audioUrl! : video.downloadUrl;

    final dir = Directory('${(await _tempDir()).path}/nowater');
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
    } on FileSystemException {
      throw const DownloadFailure(
        FailureKind.storage,
        'No se pudo preparar el almacenamiento temporal.',
      );
    }

    var file = File('${dir.path}/nowater_${video.id}.${audio ? 'mp3' : 'mp4'}');
    final token = cancelTokenFor(cancellation);
    final expected = audio ? null : video.sizeBytes;

    try {
      final probe = await _probe(url, token);
      var done = false;
      if (probe != null && probe.total >= minParallelBytes && parts > 1) {
        done = await _parallel(probe, file, token, onProgress);
      }
      if (!done) {
        await _single(probe?.uri ?? url, file, token, (r, t) {
          onProgress(r, t ?? probe?.total ?? expected);
        });
      }
    } on DioException catch (e) {
      await _cleanup(dir);
      throw mapDioError(e);
    } on FileSystemException {
      await _cleanup(dir);
      throw const DownloadFailure(
        FailureKind.storage,
        'No hay espacio suficiente o no se pudo escribir el archivo.',
      );
    }

    final kind = await _sniff(file);
    final valid = audio ? kind != _Kind.other : kind == _Kind.mp4;
    if (!valid) {
      await _cleanup(dir);
      throw DownloadFailure(
        FailureKind.provider,
        audio
            ? 'El archivo recibido no es un audio válido.'
            : 'El archivo recibido no es un video válido.',
      );
    }
    // Algunos audios llegan como AAC en contenedor MP4.
    if (audio && kind == _Kind.mp4) {
      file = await file.rename(file.path.replaceFirst(RegExp(r'\.mp3$'), '.m4a'));
    }
    return file.path;
  }

  /// Pide el primer byte para saber el tamaño real, si admite rangos y la URL
  /// final tras las redirecciones. Devuelve null si no se pudo averiguar.
  Future<_Probe?> _probe(Uri url, CancelToken token) async {
    try {
      final res = await _dio.getUri<ResponseBody>(
        url,
        cancelToken: token,
        options: Options(
          responseType: ResponseType.stream,
          headers: {'User-Agent': userAgent, 'Range': 'bytes=0-0'},
          validateStatus: (s) => s != null && s < 400,
        ),
      );
      // No se lee el cuerpo: si el servidor ignoró el rango, no se descarga.
      unawaited(res.data?.stream.listen(null).cancel());
      final range = res.headers.value('content-range');
      final total = range == null
          ? null
          : int.tryParse(RegExp(r'/(\d+)$').firstMatch(range)?.group(1) ?? '');
      if (res.statusCode != 206 || total == null || total <= 0) return null;
      return _Probe(res.realUri, total);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) rethrow;
      return null;
    }
  }

  Future<void> _single(
    Uri url,
    File file,
    CancelToken token,
    ProgressCallback onProgress,
  ) {
    return _dio.downloadUri(
      url,
      file.path,
      cancelToken: token,
      options: Options(
        headers: {'User-Agent': userAgent},
        receiveTimeout: const Duration(minutes: 2),
      ),
      onReceiveProgress: (received, total) =>
          onProgress(received, total > 0 ? total : null),
    );
  }

  /// Descarga en trozos paralelos. Devuelve false si el servidor no respetó
  /// los rangos o algún trozo falló, para recurrir a la descarga normal.
  Future<bool> _parallel(
    _Probe probe,
    File file,
    CancelToken token,
    ProgressCallback onProgress,
  ) async {
    final total = probe.total;
    final chunk = (total / parts).ceil();
    final received = List<int>.filled(parts, 0);
    final partFiles = <File>[];

    Future<void> fetch(int i) async {
      final start = i * chunk;
      final end = (start + chunk > total ? total : start + chunk) - 1;
      final part = File('${file.path}.part$i');
      partFiles.add(part);
      await _dio.downloadUri(
        probe.uri,
        part.path,
        cancelToken: token,
        options: Options(
          headers: {'User-Agent': userAgent, 'Range': 'bytes=$start-$end'},
          receiveTimeout: const Duration(minutes: 2),
        ),
        onReceiveProgress: (r, _) {
          received[i] = r;
          onProgress(received.fold(0, (a, b) => a + b), total);
        },
      );
      if (await part.length() != end - start + 1) {
        throw const _RangeIgnored();
      }
    }

    try {
      await Future.wait([for (var i = 0; i < parts; i++) fetch(i)]);
    } on DioException catch (e) {
      await _deleteAll(partFiles);
      if (e.type == DioExceptionType.cancel) rethrow;
      return false;
    } on _RangeIgnored {
      await _deleteAll(partFiles);
      return false;
    }

    partFiles.sort((a, b) => a.path.compareTo(b.path));
    final sink = file.openWrite();
    try {
      for (final p in partFiles) {
        await sink.addStream(p.openRead());
      }
    } finally {
      await sink.close();
      await _deleteAll(partFiles);
    }
    return true;
  }

  /// Identifica el tipo por la cabecera del archivo.
  static Future<_Kind> _sniff(File file) async {
    if (!await file.exists()) return _Kind.other;
    final raf = await file.open();
    try {
      final h = await raf.read(12);
      if (h.length >= 8 && String.fromCharCodes(h.sublist(4, 8)) == 'ftyp') {
        return _Kind.mp4;
      }
      if (h.length >= 3 && String.fromCharCodes(h.sublist(0, 3)) == 'ID3') {
        return _Kind.mp3;
      }
      if (h.length >= 2 && h[0] == 0xFF && (h[1] & 0xE0) == 0xE0) {
        return _Kind.mp3;
      }
      return _Kind.other;
    } finally {
      await raf.close();
    }
  }

  static Future<void> _deleteAll(List<File> files) async {
    for (final f in files) {
      try {
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  static Future<void> _cleanup(Directory dir) async {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}

enum _Kind { mp4, mp3, other }

class _Probe {
  const _Probe(this.uri, this.total);

  final Uri uri;
  final int total;
}

class _RangeIgnored implements Exception {
  const _RangeIgnored();
}
