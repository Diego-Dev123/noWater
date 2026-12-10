import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowater/domain/video.dart';
import 'package:nowater/main.dart';
import 'package:nowater/presentation/download_controller.dart';

/// Pantalla de móvil típica (360x780 dp).
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('pantalla principal y error de enlace inválido', (tester) async {
    _phone(tester);
    await tester.pumpWidget(const ProviderScope(child: NoWaterApp()));
    expect(find.text('NoWater', findRichText: true), findsOneWidget);
    expect(find.text('Tu video. Sin marcas.'), findsOneWidget);
    expect(find.text('Descargar'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hola');
    await tester.tap(find.text('Descargar'));
    await tester.pumpAndSettle();
    expect(find.text('Pega un enlace válido de TikTok.'), findsOneWidget);
  });

  testWidgets('elegir Audio MP3 cambia el formato', (tester) async {
    _phone(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const NoWaterApp()),
    );
    expect(container.read(formatProvider), MediaFormat.video);
    await tester.tap(find.text('Audio MP3'));
    await tester.pump();
    expect(container.read(formatProvider), MediaFormat.audio);
  });

  testWidgets('ajustes: desactivar HD cambia la etiqueta', (tester) async {
    _phone(tester);
    await tester.pumpWidget(const ProviderScope(child: NoWaterApp()));
    expect(find.text('Video HD'), findsOneWidget);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Video'), findsOneWidget);
  });
}
