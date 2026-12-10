import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'presentation/home_page.dart';
import 'presentation/nw_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: NwColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ProviderScope(child: NoWaterApp()));
}

class NoWaterApp extends StatelessWidget {
  const NoWaterApp({super.key});

  static final ThemeData _theme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: NwColors.background,
    colorScheme: const ColorScheme.dark(
      primary: NwColors.accent,
      onPrimary: NwColors.text,
      secondaryContainer: NwColors.chip,
      onSecondaryContainer: NwColors.text,
      surface: NwColors.background,
      onSurface: NwColors.text,
      surfaceContainerHighest: NwColors.field,
      outline: NwColors.border,
      error: NwColors.error,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: NwColors.text,
      selectionColor: Color(0x66A855F7),
      selectionHandleColor: NwColors.text,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: NwColors.accent,
      linearTrackColor: NwColors.chip,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoWater',
      debugShowCheckedModeBanner: false,
      theme: _theme,
      home: const HomePage(),
    );
  }
}
