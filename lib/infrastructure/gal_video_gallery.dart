import 'dart:io';

import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/failures.dart';
import '../domain/ports.dart';
import '../domain/video.dart';

/// Guarda videos en la galería (álbum "NoWater") con `gal` y audios en la
/// carpeta Música de Android mediante MediaStore (ver MainActivity.kt).
/// En iOS no existe una carpeta de música pública: se abre la hoja de
/// compartir para que el usuario elija dónde guardarlo (p. ej. Archivos).
class GalVideoGallery implements VideoGallery {
  static const _album = 'NoWater';
  static const _channel = MethodChannel('nowater/media');

  @override
  Future<void> save(
    String path, {
    required MediaFormat format,
    String title = '',
  }) async {
    try {
      if (format == MediaFormat.video) {
        await _ensurePermission();
        await Gal.putVideo(path, album: _album);
      } else if (Platform.isAndroid) {
        await _ensurePermission();
        await _channel.invokeMethod<String>('saveAudio', {
          'path': path,
          'name': _fileName(title, path),
          'mime': path.endsWith('.m4a') ? 'audio/mp4' : 'audio/mpeg',
        });
      } else {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(path)], title: title),
        );
      }
    } on GalException catch (e) {
      throw DownloadFailure(
        e.type == GalExceptionType.permissionDenied
            ? FailureKind.permission
            : FailureKind.storage,
        e.type == GalExceptionType.permissionDenied
            ? 'Permite el acceso a la galería para guardar el video.'
            : e.type == GalExceptionType.notEnoughSpace
                ? 'No hay espacio suficiente en el dispositivo.'
                : 'No se pudo guardar el video en la galería.',
      );
    } on PlatformException {
      throw const DownloadFailure(
        FailureKind.storage,
        'No se pudo guardar el audio en la carpeta Música.',
      );
    }
  }

  static Future<void> _ensurePermission() async {
    if (await Gal.hasPermission(toAlbum: true)) return;
    if (!await Gal.requestPermission(toAlbum: true)) {
      throw const DownloadFailure(
        FailureKind.permission,
        'Permite el acceso al almacenamiento para guardar el archivo.',
      );
    }
  }

  /// Nombre legible a partir del título del TikTok.
  static String _fileName(String title, String path) {
    final ext = path.substring(path.lastIndexOf('.'));
    var base = title
        .replaceAll(RegExp(r'#\S+'), '')
        .replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (base.length > 60) base = base.substring(0, 60).trim();
    if (base.isEmpty) base = 'NoWater_${DateTime.now().millisecondsSinceEpoch}';
    return '$base$ext';
  }
}
