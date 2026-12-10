import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/video.dart';
import 'nw_colors.dart';

/// Resultado de una descarga: portada, título y acciones.
/// Sustituye al antiguo reproductor, que mostraba un recuadro negro en
/// muchos Android mientras el video no se reproducía.
class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.video, required this.onNew});

  final DownloadedVideo video;
  final VoidCallback onNew;

  bool get _audio => video.format == MediaFormat.audio;

  Future<void> _share(BuildContext context) async {
    // iPad exige un punto de anclaje para la hoja de compartir.
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            video.path,
            mimeType: _audio
                ? (video.path.endsWith('.m4a') ? 'audio/mp4' : 'audio/mpeg')
                : 'video/mp4',
          ),
        ],
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = video.sizeBytes;
    final details = [
      _audio ? 'Audio' : 'Video MP4',
      if (size != null) '${(size / 1048576).toStringAsFixed(1)} MB',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NwColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NwColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Cover(url: video.coverUrl, audio: _audio),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: NwColors.success,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _audio
                                ? 'Guardado en Música'
                                : 'Guardado en la galería',
                            style: const TextStyle(
                              color: NwColors.success,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      video.title.isEmpty ? 'Video de TikTok' : video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NwColors.text,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      details,
                      style:
                          const TextStyle(color: NwColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CardButton(
                  icon: Icons.ios_share_rounded,
                  label: 'Compartir',
                  onTap: () => _share(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CardButton(
                  icon: Icons.add_rounded,
                  label: 'Nueva descarga',
                  onTap: onNew,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url, required this.audio});

  final Uri? url;
  final bool audio;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(
      child: Icon(
        audio ? Icons.music_note_rounded : Icons.play_arrow_rounded,
        color: NwColors.accent,
        size: 30,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 66,
        height: 88,
        color: NwColors.accentSoft,
        child: url == null
            ? placeholder
            : Image.network(
                url.toString(),
                fit: BoxFit.cover,
                cacheWidth: 200,
                errorBuilder: (_, _, _) => placeholder,
                frameBuilder: (_, child, frame, sync) => frame == null && !sync
                    ? placeholder
                    : child,
              ),
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, overflow: TextOverflow.ellipsis),
        style: OutlinedButton.styleFrom(
          foregroundColor: NwColors.text,
          side: const BorderSide(color: NwColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
    );
  }
}
