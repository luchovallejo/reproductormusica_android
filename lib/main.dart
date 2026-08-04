import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:provider/provider.dart';
import 'utils/audio_handler.dart';
import 'utils/cover_art_helper.dart';
import 'utils/theme_provider.dart'; // ✅ NUEVO
import 'screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MetadataGod.initialize();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.lucho.reproductormusica.audio',
    androidNotificationChannelName: 'Reproducción de música',
    androidNotificationOngoing: true,
  );

  await CoverArtHelper.initialize();

  // ✅ Cargar el tema guardado ANTES de pintar la app
  final themeProvider = ThemeProvider();
  await themeProvider.loadSavedTheme();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AudioHandler()),
        ChangeNotifierProvider.value(value: themeProvider), // ✅ NUEVO
      ],
      child: const MiReproductorApp(),
    ),
  );
}

class MiReproductorApp extends StatelessWidget {
  const MiReproductorApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ La app entera se reconstruye al cambiar el tema
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Mi Música',
          debugShowCheckedModeBanner: false,
          theme: themeProvider.materialTheme,
          home: const MainScreen(),
        );
      },
    );
  }
}
