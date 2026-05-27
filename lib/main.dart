import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:provider/provider.dart';

import 'providers/music_provider.dart';
import 'screens/splash_screen.dart';
import 'services/audio_handler.dart';
import 'theme/app_theme.dart';

late final MusicAudioHandler audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _setupLogging();

  // NOTE: permissions are requested in MusicProvider.init() — AFTER the
  // Activity is attached. Requesting them here (before runApp) throws
  // "Unable to detect current Android Activity".
  audioHandler = await AudioService.init(
    builder: () => MusicAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.musico.audio',
      androidNotificationChannelName: 'Musico playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
      androidShowNotificationBadge: true,
    ),
  );

  runApp(const MusicApp());
}

void _setupLogging() {
  Logger.root.level = Level.WARNING;
  Logger.root.onRecord.listen((rec) {
    debugPrint('[${rec.level.name}] ${rec.loggerName}: ${rec.message}');
  });
}

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MusicProvider(audioHandler)..init(),
      child: MaterialApp(
        title: 'Musico',
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
      ),
    );
  }
}
