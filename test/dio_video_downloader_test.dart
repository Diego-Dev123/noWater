import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/domain/failures.dart';
import 'package:nowater/domain/ports.dart';
import 'package:nowater/domain/video.dart';
import 'package:nowater/infrastructure/dio_video_downloader.dart';

/// Servidor HTTP local que sirve un "MP4" falso, con o sin soporte de rangos.
class _Server {
  _Server(this.body, {required this.ranges});

  final Uint8List body;
  final bool ranges;
  late HttpServer _http;
  final rangeRequests = <String>[];
  int fullRequests = 0;

  Uri get url => Uri.parse('http://127.0.0.1:${_http.port}/v.mp4');

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((req) async {
      final range = req.headers.value('range');
      final res = req.response..headers.contentType = ContentType('video', 'mp4');
      final m = range == null ? null : RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range);
      if (ranges && m != null) {
        rangeRequests.add(range!);
        final start = int.parse(m.group(1)!);
        final end = min(int.parse(m.group(2)!), body.length - 1);
        res
          ..statusCode = 206
          ..headers.set('content-range', 'bytes $start-$end/${body.length}')
          ..contentLength = end - start + 1
          ..add(body.sublist(start, end + 1));
      } else {
        fullRequests++;
        res
          ..contentLength = body.length
          ..add(body);
      }
      await res.close();
    });
  }

  Future<void> stop() => _http.close(force: true);
}

Uint8List _fakeMp4(int size) {
  final rnd = Random(7);
  final b = Uint8List.fromList(List.generate(size, (_) => rnd.nextInt(256)));
  b.setAll(4, 'ftyp'.codeUnits);
  return b;
}

void main() {
  late Directory tmp;
  setUp(() async => tmp = await Directory.systemTemp.createTemp('nw_test'));
  tearDown(() async => tmp.delete(recursive: true));

  Future<(String, List<int>)> run(_Server s, {int parts = 4}) async {
    final progress = <int>[];
    final path = await DioVideoDownloader(Dio(), () async => tmp, parts: parts, minParallelBytes: 1024).download(
      RemoteVideo(id: 'x', title: '', downloadUrl: s.url),
      format: MediaFormat.video,
      onProgress: (r, _) => progress.add(r),
      cancellation: Cancellation(),
    );
    return (path, progress);
  }

  test('descarga en paralelo y une los trozos sin corromper el archivo', () async {
    final body = _fakeMp4(3 * 1024 * 1024 + 123);
    final s = _Server(body, ranges: true);
    await s.start();
    addTearDown(s.stop);

    final (path, progress) = await run(s);
    expect(await File(path).readAsBytes(), body);
    expect(s.rangeRequests.length, 1 + 4); // sondeo + 4 trozos
    expect(s.fullRequests, 0);
    expect(progress.last, body.length);
    expect(tmp.listSync(recursive: true).where((f) => f.path.contains('.part')), isEmpty);
  });

  test('sin soporte de rangos usa una única descarga', () async {
    final body = _fakeMp4(2 * 1024 * 1024);
    final s = _Server(body, ranges: false);
    await s.start();
    addTearDown(s.stop);

    final (path, _) = await run(s);
    expect(await File(path).readAsBytes(), body);
    expect(s.fullRequests, 2); // sondeo (cuerpo descartado) + descarga
  });

  test('rechaza un archivo que no es MP4 y lo borra', () async {
    final s = _Server(Uint8List.fromList('<html>error</html>'.codeUnits), ranges: false);
    await s.start();
    addTearDown(s.stop);

    await expectLater(run(s), throwsA(isA<DownloadFailure>()));
    expect(tmp.listSync(recursive: true).whereType<File>(), isEmpty);
  });
}
