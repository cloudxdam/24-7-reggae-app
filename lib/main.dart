import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:reggae_24_7/app.dart';
import 'package:reggae_24_7/features/radio/radio_audio_handler.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The player layout centres the play button; portrait keeps the top
  // and bottom groups far enough apart that they never overlap.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Register the audio handler before runApp builds the UI.
  final handler = await AudioService.init(
    builder: RadioAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.dpdev.reggae247.audio',
      androidNotificationChannelName: '24-7 Reggae',
      androidNotificationOngoing: true,
    ),
  );

  runApp(MyApp(controller: RadioPlayerController(handler: handler)));
}
