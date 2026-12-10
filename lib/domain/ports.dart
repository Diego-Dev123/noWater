import 'tiktok_link.dart';
import 'video.dart';

/// Señal de cancelación independiente de cualquier librería HTTP.
class Cancellation {
  bool _cancelled = false;
  final _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

typedef ProgressCallback = void Function(int received, int? total);

/// Puerto: obtiene las URL del archivo original sin marca de agua.
abstract interface class VideoSource {
  Future<RemoteVideo> resolve(
    TikTokLink link,
    Cancellation cancellation, {
    bool hd = true,
  });
}

/// Puerto: descarga un archivo remoto a un fichero temporal.
abstract interface class VideoDownloader {
  Future<String> download(
    RemoteVideo video, {
    required MediaFormat format,
    required ProgressCallback onProgress,
    required Cancellation cancellation,
  });
}

/// Puerto: guarda el archivo en el dispositivo (galería o música).
abstract interface class VideoGallery {
  Future<void> save(String path, {required MediaFormat format, String title});
}
