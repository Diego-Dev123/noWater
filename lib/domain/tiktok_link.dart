import 'failures.dart';

/// Enlace de TikTok validado. Acepta el texto completo que comparte la app
/// de TikTok (extrae la primera URL que encuentra).
class TikTokLink {
  const TikTokLink._(this.uri);

  final Uri uri;

  static const _shortHosts = {'vm.tiktok.com', 'vt.tiktok.com'};
  static final _urlPattern = RegExp(r'https?://[^\s]+', caseSensitive: false);

  /// Enlace acortado (vm/vt.tiktok.com o tiktok.com/t/...).
  bool get isShort =>
      _shortHosts.contains(uri.host) || uri.path.startsWith('/t/');

  static TikTokLink parse(String input) {
    final text = input.trim();
    var raw = _urlPattern.firstMatch(text)?.group(0);
    if (raw == null && text.toLowerCase().contains('tiktok.com/')) {
      raw = 'https://$text';
    }
    final uri = raw == null ? null : Uri.tryParse(raw);
    if (uri == null ||
        !(uri.host == 'tiktok.com' || uri.host.endsWith('.tiktok.com'))) {
      throw const DownloadFailure(
        FailureKind.invalidLink,
        'Pega un enlace válido de TikTok.',
      );
    }
    final link = TikTokLink._(uri.replace(scheme: 'https'));
    if (!link.isShort && !uri.path.contains('/video/')) {
      throw const DownloadFailure(
        FailureKind.invalidLink,
        'El enlace no apunta a un video de TikTok.',
      );
    }
    return link;
  }

  @override
  String toString() => uri.toString();
}
