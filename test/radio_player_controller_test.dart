import 'package:flutter_test/flutter_test.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';

void main() {
  test('retry delays respect the one-request-per-minute policy', () {
    for (final delay in RadioPlayerController.defaultRetryDelays) {
      expect(delay, greaterThanOrEqualTo(const Duration(seconds: 60)));
    }
  });

  test('delayFor backs off then holds at the last entry', () {
    final delays = RadioPlayerController.defaultRetryDelays;
    expect(
      RadioPlayerController.delayFor(0, delays),
      const Duration(seconds: 60),
    );
    expect(
      RadioPlayerController.delayFor(1, delays),
      const Duration(seconds: 120),
    );
    expect(
      RadioPlayerController.delayFor(2, delays),
      const Duration(seconds: 240),
    );
    expect(
      RadioPlayerController.delayFor(9, delays),
      const Duration(seconds: 240),
    );
  });

  test('minimum attempt interval honors the policy', () {
    expect(
      RadioPlayerController.defaultMinAttemptInterval,
      greaterThanOrEqualTo(const Duration(seconds: 60)),
    );
  });
}
