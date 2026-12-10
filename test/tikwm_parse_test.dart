import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/domain/failures.dart';
import 'package:nowater/infrastructure/tikwm_video_source.dart';

void main() {
  test('prefiere hdplay y su tamaño', () {
    final v = TikWmVideoSource.parseResponse({
      'code': 0,
      'data': {'id': '1', 'title': ' t ', 'play': 'https://a/sd.mp4', 'hdplay': 'https://a/hd.mp4', 'size': 10, 'hd_size': 20},
    });
    expect(v.downloadUrl.toString(), 'https://a/hd.mp4');
    expect(v.sizeBytes, 20);
    expect(v.title, 't');
  });

  test('usa play si no hay hdplay y resuelve rutas relativas', () {
    final v = TikWmVideoSource.parseResponse({
      'code': 0,
      'data': {'id': '1', 'play': '/video/media/play/1.mp4', 'hdplay': ''},
    });
    expect(v.downloadUrl.toString(), 'https://www.tikwm.com/video/media/play/1.mp4');
  });

  test('lee audio y portada; sin HD usa play', () {
    final v = TikWmVideoSource.parseResponse({
      'code': 0,
      'data': {'id': '1', 'play': 'https://a/sd.mp4', 'hdplay': 'https://a/hd.mp4', 'music': 'https://a/m.mp3', 'cover': 'https://a/c.jpg', 'size': 10, 'hd_size': 20},
    }, hd: false);
    expect(v.downloadUrl.toString(), 'https://a/sd.mp4');
    expect(v.sizeBytes, 10);
    expect(v.audioUrl.toString(), 'https://a/m.mp3');
    expect(v.coverUrl.toString(), 'https://a/c.jpg');
  });

  test('video privado o inexistente', () {
    expect(
      () => TikWmVideoSource.parseResponse({'code': -1, 'msg': 'Url parsing is failed! Please check url.'}),
      throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.unavailable)),
    );
  });

  test('carrusel de fotos', () {
    expect(
      () => TikWmVideoSource.parseResponse({'code': 0, 'data': {'id': '1', 'play': 'https://a/x.mp3', 'images': ['https://a/1.jpg']}}),
      throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.notAVideo)),
    );
  });

  test('límite del proveedor', () {
    expect(
      () => TikWmVideoSource.parseResponse({'code': -1, 'msg': 'Free Api Limit: 1 request/second.'}),
      throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.provider)),
    );
  });
}
