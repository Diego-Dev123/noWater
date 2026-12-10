import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'download_controller.dart';
import 'nw_colors.dart';

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: NwColors.card,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hd = ref.watch(hdProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Ajustes',
                style: TextStyle(
                  color: NwColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SwitchListTile(
              value: hd,
              onChanged: ref.read(hdProvider.notifier).set,
              activeThumbColor: NwColors.text,
              activeTrackColor: NwColors.accentStrong,
              title: const Text(
                'Calidad HD',
                style: TextStyle(color: NwColors.text),
              ),
              subtitle: const Text(
                'Desactívalo para descargas más rápidas y ligeras.',
                style: TextStyle(color: NwColors.muted, fontSize: 13),
              ),
            ),
            const Divider(color: NwColors.border, indent: 16, endIndent: 16),
            const ListTile(
              leading: Icon(Icons.folder_outlined, color: NwColors.muted),
              title: Text(
                'Dónde se guarda',
                style: TextStyle(color: NwColors.text),
              ),
              subtitle: Text(
                'Videos: galería, álbum NoWater.\nAudios: Música/NoWater.',
                style: TextStyle(color: NwColors.muted, fontSize: 13),
              ),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline, color: NwColors.muted),
              title: Text(
                'Acerca de NoWater',
                style: TextStyle(color: NwColors.text),
              ),
              subtitle: Text(
                'Descarga videos de TikTok sin marca de agua. '
                'Usa el servicio gratuito TikWM.',
                style: TextStyle(color: NwColors.muted, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
