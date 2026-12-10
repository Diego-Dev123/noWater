/// Qué se quiere guardar de la publicación.
enum MediaFormat { video, audio }

/// Publicación resuelta por el proveedor, lista para descargar.
class RemoteVideo {
  const RemoteVideo({
    required this.id,
    required this.title,
    required this.downloadUrl,
    this.sizeBytes,
    this.audioUrl,
    this.coverUrl,
  });

  final String id;
  final String title;

  /// MP4 sin marca de agua.
  final Uri downloadUrl;
  final int? sizeBytes;

  /// Pista de audio (MP3), si el proveedor la ofrece.
  final Uri? audioUrl;

  /// Miniatura del video.
  final Uri? coverUrl;
}

/// Archivo ya descargado y guardado en el dispositivo.
class DownloadedVideo {
  const DownloadedVideo({
    required this.path,
    required this.title,
    required this.format,
    this.coverUrl,
    this.sizeBytes,
  });

  final String path;
  final String title;
  final MediaFormat format;
  final Uri? coverUrl;
  final int? sizeBytes;
}
