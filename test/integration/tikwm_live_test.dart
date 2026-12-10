@Tags(['network'])
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/domain/ports.dart';
import 'package:nowater/domain/tiktok_link.dart';
import 'package:nowater/domain/video.dart';
import 'package:nowater/infrastructure/dio_video_downloader.dart';
import 'package:nowater/infrastructure/tikwm_video_source.dart';

/// Prueba real contra TikWM y la CDN de TikTok (sin mocks).
/// flutter test --tags network
void main() {
  test('resuelve y descarga un MP4 real sin marca de agua', () async {
    final dio = Dio();
    final tmp = await Directory.systemTemp.createTemp('nowater_live');
    final link = TikTokLink.parse('https://www.tiktok.com/@tiktok/video/7106594312292453675');
    final video = await TikWmVideoSource(dio).resolve(link, Cancellation());
    expect(video.downloadUrl.path, isNot(contains('pve')));

    var last = 0;
    int? total;
    final path = await DioVideoDownloader(dio, () async => tmp).download(
      video,
      format: MediaFormat.video,
      onProgress: (r, t) {
        last = r;
        total = t;
      },
      cancellation: Cancellation(),
    );
    final size = await File(path).length();
    stdout.writeln('Descargado: $path ($size bytes, total=$total)');
    expect(size, greaterThan(100000));
    expect(last, size);
    await tmp.delete(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
