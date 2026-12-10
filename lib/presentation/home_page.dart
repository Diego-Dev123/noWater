import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/download_video.dart';
import '../domain/video.dart';
import 'download_controller.dart';
import 'nw_colors.dart';
import 'result_card.dart';
import 'settings_sheet.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _link = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) return;
    _link.text = text;
    _link.selection = TextSelection.collapsed(offset: text.length);
  }

  void _download() {
    FocusScope.of(context).unfocus();
    ref.read(downloadControllerProvider.notifier).start(_link.text);
  }

  void _newDownload() {
    _link.clear();
    ref.read(downloadControllerProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(downloadControllerProvider);
    final format = ref.watch(formatProvider);
    final hd = ref.watch(hdProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final working = state is Working;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _Header(onSettings: () => showSettingsSheet(context)),
                const SizedBox(height: 44),
                const _Hero(),
                const SizedBox(height: 40),
                _LinkField(
                  controller: _link,
                  enabled: !working,
                  onPaste: _paste,
                  onSubmit: _download,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FormatOption(
                        icon: Icons.videocam_outlined,
                        label: hd ? 'Video HD' : 'Video',
                        selected: format == MediaFormat.video,
                        onTap: working
                            ? null
                            : () => ref
                                .read(formatProvider.notifier)
                                .select(MediaFormat.video),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FormatOption(
                        icon: Icons.music_note_outlined,
                        label: 'Audio MP3',
                        selected: format == MediaFormat.audio,
                        onTap: working
                            ? null
                            : () => ref
                                .read(formatProvider.notifier)
                                .select(MediaFormat.audio),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _MainButton(
                  working: working,
                  onDownload: _download,
                  onCancel: controller.cancel,
                ),
                const SizedBox(height: 16),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: switch (state) {
                    Idle() => const SizedBox(width: double.infinity),
                    Working() => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _Progress(state),
                      ),
                    Failed(:final failure) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _ErrorBox(
                          message: failure.message,
                          onRetry:
                              failure.retryable ? controller.retry : null,
                        ),
                      ),
                    Done(:final video) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ResultCard(video: video, onNew: _newDownload),
                      ),
                  },
                ),
                const _Footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'No', style: TextStyle(color: NwColors.text)),
              TextSpan(text: 'Water', style: TextStyle(color: NwColors.accent)),
            ],
          ),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Ajustes',
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined, color: NwColors.muted),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: NwColors.accentSoft,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: NwColors.accentBorder.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: NwColors.accent.withValues(alpha: 0.18),
                blurRadius: 32,
              ),
            ],
          ),
          child: const Icon(
            Icons.download_rounded,
            color: NwColors.accent,
            size: 52,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Tu video. Sin marcas.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: NwColors.text,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Descarga tus videos en segundos.',
          textAlign: TextAlign.center,
          style: TextStyle(color: NwColors.muted, fontSize: 15),
        ),
      ],
    );
  }
}

class _LinkField extends StatelessWidget {
  const _LinkField({
    required this.controller,
    required this.enabled,
    required this.onPaste,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onPaste;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.only(left: 16, right: 12),
      decoration: BoxDecoration(
        color: NwColors.field,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NwColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.link_rounded, color: NwColors.faint, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(color: NwColors.text, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Enlace de TikTok',
                hintStyle: TextStyle(color: NwColors.faint, fontSize: 15),
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: NwColors.chip,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: enabled ? onPaste : null,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Text(
                  'Pegar',
                  style: TextStyle(
                    color: NwColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatOption extends StatelessWidget {
  const _FormatOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? NwColors.accent : NwColors.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? NwColors.accentSoft : NwColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? NwColors.accentBorder : NwColors.card,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 90,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 10),
                Text(label, style: TextStyle(color: color, fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MainButton extends StatelessWidget {
  const _MainButton({
    required this.working,
    required this.onDownload,
    required this.onCancel,
  });

  final bool working;
  final VoidCallback onDownload;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    const label = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    return SizedBox(
      height: 60,
      child: working
          ? OutlinedButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.close_rounded),
              label: const Text('Cancelar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: NwColors.text,
                side: const BorderSide(color: NwColors.border),
                shape: shape,
                textStyle: label,
              ),
            )
          : FilledButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download_rounded, size: 22),
              label: const Text('Descargar'),
              style: FilledButton.styleFrom(
                backgroundColor: NwColors.accentStrong,
                foregroundColor: NwColors.text,
                shape: shape,
                textStyle: label,
              ),
            ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.verified_user_outlined, color: NwColors.faint, size: 15),
        SizedBox(width: 8),
        Flexible(
          child: Text(
            'Sin anuncios · Sin registro · Gratis',
            textAlign: TextAlign.center,
            style: TextStyle(color: NwColors.muted, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: NwColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NwColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: NwColors.error, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: NwColors.error, fontSize: 13),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: NwColors.text),
              child: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.state);

  final Working state;

  static String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final fraction = state.fraction;
    final label = switch (state.stage) {
      DownloadStage.resolving => 'Procesando enlace…',
      DownloadStage.saving => 'Guardando…',
      DownloadStage.downloading => fraction == null
          ? 'Descargando ${_mb(state.received)} MB'
          : 'Descargando ${(fraction * 100).toStringAsFixed(0)} % · '
              '${_mb(state.received)} / ${_mb(state.total!)} MB',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: state.stage == DownloadStage.downloading ? fraction : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: NwColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}
