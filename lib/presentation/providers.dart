import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../application/download_video.dart';
import '../infrastructure/dio_video_downloader.dart';
import '../infrastructure/gal_video_gallery.dart';
import '../infrastructure/tikwm_video_source.dart';

/// Composición: aquí se conectan los puertos con sus adaptadores.
/// Un único Dio para toda la app: reutiliza conexiones (keep-alive).
final dioProvider = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      persistentConnection: true,
    ),
  ),
);

final downloadVideoProvider = Provider<DownloadVideo>((ref) {
  final dio = ref.watch(dioProvider);
  return DownloadVideo(
    source: TikWmVideoSource(dio),
    downloader: DioVideoDownloader(dio, getTemporaryDirectory),
    gallery: GalVideoGallery(),
  );
});
