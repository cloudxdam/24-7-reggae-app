import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:reggae_24_7/app.dart';
import 'package:reggae_24_7/features/radio/radio_audio_handler.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // On Linux and Windows the audio backend is media_kit; on every other
  // platform this call is a no-op (just_audio handles them natively).
  JustAudioMediaKit.ensureInitialized();

  // The player layout centres the play button; portrait keeps the top
  // and bottom groups far enough apart that they never overlap.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // audio_service has no Windows implementation, so skip its init there and
  // build the handler directly. Playback still works without OS media keys.
  final handler = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
      ? RadioAudioHandler()
      : await AudioService.init(
          builder: RadioAudioHandler.new,
          config: const AudioServiceConfig(
            androidNotificationChannelId: 'com.dpdev.reggae247.audio',
            androidNotificationChannelName: '24-7 Reggae',
            androidNotificationOngoing: true,
          ),
        );

  runApp(MyApp(controller: RadioPlayerController(handler: handler)));
}
