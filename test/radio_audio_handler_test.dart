import 'package:flutter_test/flutter_test.dart';
import 'package:reggae_24_7/features/radio/radio_audio_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'notification play/pause/stop notify the controller callbacks',
    () async {
      final handler = RadioAudioHandler();
      var plays = 0;
      var pauses = 0;
      var stops = 0;
      handler.onPlay = () => plays++;
      handler.onPause = () => pauses++;
      handler.onStop = () => stops++;

      await handler.play();
      await handler.pause();
      await handler.stop();

      expect((plays, pauses, stops), (1, 1, 1));
    },
  );
}
