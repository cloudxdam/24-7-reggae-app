import 'package:flutter_test/flutter_test.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';

void main() {
  test('retry delays respect the one-request-per-minute policy', () {
    for (final delay in RadioPlayerController.defaultRetryDelays) {
      expect(delay, greaterThanOrEqualTo(const Duration(seconds: 60)));
    }
  });
}
