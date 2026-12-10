import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/application/download_video.dart';
import 'package:nowater/domain/failures.dart';
import 'package:nowater/domain/ports.dart';
import 'package:nowater/domain/tiktok_link.dart';
import 'package:nowater/domain/video.dart';

class _Source implements VideoSource {
  _Source({this.withAudio = true});
  final bool withAudio;
  TikTokLink? received;
  bool? hd;
  @override
  Future<RemoteVideo> resolve(TikTokLink link, Cancellation c, {bool hd = true}) async {
    received = link;
    this.hd = hd;
    return RemoteVideo(
      id: '1',
      title: 'demo',
      downloadUrl: Uri.parse('https://x/1.mp4'),
      sizeBytes: 100,
      audioUrl: withAudio ? Uri.parse('https://x/1.mp3') : null,
      coverUrl: Uri.parse('https://x/1.jpg'),
    );
  }
}

class _Downloader implements VideoDownloader {
  _Downloader({this.cancelDuring = false});
  final bool cancelDuring;
  MediaFormat? format;
  @override
  Future<String> download(RemoteVideo v, {required MediaFormat format, required ProgressCallback onProgress, required Cancellation cancellation}) async {
    this.format = format;
    onProgress(50, v.sizeBytes);
    if (cancelDuring) cancellation.cancel();
    onProgress(100, v.sizeBytes);
    return format == MediaFormat.audio ? '/tmp/1.mp3' : '/tmp/1.mp4';
  }
}

class _Gallery implements VideoGallery {
  final saved = <String>[];
  final formats = <MediaFormat>[];
  @override
  Future<void> save(String path, {required MediaFormat format, String title = ''}) async {
    saved.add(path);
    formats.add(format);
  }
}

void main() {
  test('flujo completo: resuelve, descarga con progreso y guarda', () async {
    final source = _Source();
    final gallery = _Gallery();
    final stages = <DownloadStage>[];
    final progress = <int>[];
    final result = await DownloadVideo(source: source, downloader: _Downloader(), gallery: gallery)(
      'https://www.tiktok.com/@a/video/1',
      cancellation: Cancellation(),
      onStage: stages.add,
      onProgress: (r, _) => progress.add(r),
    );
    expect(result.path, '/tmp/1.mp4');
    expect(result.format, MediaFormat.video);
    expect(result.coverUrl.toString(), 'https://x/1.jpg');
    expect(gallery.saved, ['/tmp/1.mp4']);
    expect(stages, DownloadStage.values);
    expect(progress, [50, 100]);
    expect(source.hd, isTrue);
  });

  test('audio: descarga y guarda como audio, respetando HD', () async {
    final source = _Source();
    final downloader = _Downloader();
    final gallery = _Gallery();
    final result = await DownloadVideo(source: source, downloader: downloader, gallery: gallery)(
      'https://www.tiktok.com/@a/video/1',
      format: MediaFormat.audio,
      hd: false,
      cancellation: Cancellation(),
      onStage: (_) {},
      onProgress: (_, _) {},
    );
    expect(result.path, '/tmp/1.mp3');
    expect(downloader.format, MediaFormat.audio);
    expect(gallery.formats, [MediaFormat.audio]);
    expect(source.hd, isFalse);
  });

  test('audio no disponible', () async {
    await expectLater(
      DownloadVideo(source: _Source(withAudio: false), downloader: _Downloader(), gallery: _Gallery())(
        'https://www.tiktok.com/@a/video/1',
        format: MediaFormat.audio,
        cancellation: Cancellation(), onStage: (_) {}, onProgress: (_, _) {}),
      throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.unavailable)),
    );
  });

  test('enlace inválido no llama a los adaptadores', () async {
    final source = _Source();
    await expectLater(
      DownloadVideo(source: source, downloader: _Downloader(), gallery: _Gallery())(
        'no es un enlace', cancellation: Cancellation(), onStage: (_) {}, onProgress: (_, _) {}),
      throwsA(isA<DownloadFailure>()),
    );
    expect(source.received, isNull);
  });

  test('cancelar evita guardar en la galería', () async {
    final gallery = _Gallery();
    await expectLater(
      DownloadVideo(source: _Source(), downloader: _Downloader(cancelDuring: true), gallery: gallery)(
        'https://vm.tiktok.com/ZMabc/', cancellation: Cancellation(), onStage: (_) {}, onProgress: (_, _) {}),
      throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.cancelled)),
    );
    expect(gallery.saved, isEmpty);
  });
}
