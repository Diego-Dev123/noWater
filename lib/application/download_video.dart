import 'dart:io';

import '../domain/failures.dart';
import '../domain/ports.dart';
import '../domain/tiktok_link.dart';
import '../domain/video.dart';

enum DownloadStage { resolving, downloading, saving }

/// Caso de uso: enlace -> archivo sin marca -> dispositivo.
class DownloadVideo {
  const DownloadVideo({
    required this.source,
    required this.downloader,
    required this.gallery,
  });

  final VideoSource source;
  final VideoDownloader downloader;
  final VideoGallery gallery;

  Future<DownloadedVideo> call(
    String input, {
    MediaFormat format = MediaFormat.video,
    bool hd = true,
    required Cancellation cancellation,
    required void Function(DownloadStage stage) onStage,
    required ProgressCallback onProgress,
  }) async {
    final link = TikTokLink.parse(input);

    onStage(DownloadStage.resolving);
    final video = await source.resolve(link, cancellation, hd: hd);
    _checkCancelled(cancellation);
    if (format == MediaFormat.audio && video.audioUrl == null) {
      throw const DownloadFailure(
        FailureKind.unavailable,
        'Este video no tiene audio disponible para descargar.',
      );
    }

    onStage(DownloadStage.downloading);
    final path = await downloader.download(
      video,
      format: format,
      onProgress: onProgress,
      cancellation: cancellation,
    );
    _checkCancelled(cancellation);

    onStage(DownloadStage.saving);
    await gallery.save(path, format: format, title: video.title);

    int? size;
    try {
      size = await File(path).length();
    } on FileSystemException {
      size = null;
    }
    return DownloadedVideo(
      path: path,
      title: video.title,
      format: format,
      coverUrl: video.coverUrl,
      sizeBytes: size,
    );
  }

  void _checkCancelled(Cancellation c) {
    if (c.isCancelled) {
      throw const DownloadFailure(FailureKind.cancelled, 'Descarga cancelada.');
    }
  }
}
