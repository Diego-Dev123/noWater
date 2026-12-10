import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/domain/failures.dart';
import 'package:nowater/domain/tiktok_link.dart';

void main() {
  test('acepta enlace normal', () {
    final l = TikTokLink.parse('https://www.tiktok.com/@user/video/7106594312292453675?lang=es');
    expect(l.isShort, isFalse);
    expect(l.uri.path, '/@user/video/7106594312292453675');
  });

  test('acepta enlaces acortados', () {
    expect(TikTokLink.parse('https://vm.tiktok.com/ZMabc123/').isShort, isTrue);
    expect(TikTokLink.parse('https://vt.tiktok.com/ZSabc/').isShort, isTrue);
    expect(TikTokLink.parse('https://www.tiktok.com/t/ZTabc/').isShort, isTrue);
  });

  test('extrae la URL del texto compartido', () {
    final l = TikTokLink.parse('Mira este video! https://vm.tiktok.com/ZMabc123/ #fyp');
    expect(l.uri.host, 'vm.tiktok.com');
  });

  test('acepta sin esquema', () {
    expect(TikTokLink.parse('vm.tiktok.com/ZMabc/').uri.scheme, 'https');
  });

  for (final bad in ['', 'hola', 'https://youtube.com/watch?v=1', 'https://faketiktok.com/video/1', 'https://www.tiktok.com/@user']) {
    test('rechaza "$bad"', () {
      expect(
        () => TikTokLink.parse(bad),
        throwsA(isA<DownloadFailure>().having((f) => f.kind, 'kind', FailureKind.invalidLink)),
      );
    });
  }
}
