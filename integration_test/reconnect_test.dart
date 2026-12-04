import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';
import 'package:reggae_24_7/features/radio/radio_player_page.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('backs off against a dead endpoint without giving up', (
    tester,
  ) async {
    final controller = RadioPlayerController(
      // RFC 6761: .invalid never resolves -> fast, deterministic DNS failure.
      stationUri: Uri.parse('https://example.invalid/stream'),
      retryDelays: const [
        Duration(seconds: 2),
        Duration(seconds: 5),
        Duration(seconds: 10),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(home: RadioPlayerPage(controller: controller)),
    );

    await tester.tap(find.byIcon(Icons.play_arrow));

    // 1) A real just_audio failure -> OFFLINE badge + first retry scheduled.
    await _waitFor(() => controller.currentError != null, 15, tester);
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Stream unavailable'), findsOneWidget);
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.tap(find.byIcon(Icons.play_arrow));
    expect(controller.reconnectAttempts, 1);
    expect(controller.connectionAttempts, 1);

    // Extra taps while a retry is pending must not issue requests.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.tap(find.byIcon(Icons.play_arrow));
    expect(controller.connectionAttempts, 1);

    // 2) Full backoff: 2s + 5s + 10s -> third retry scheduled.
    await _waitFor(() => controller.reconnectAttempts == 3, 40, tester);
    expect(find.text('OFFLINE'), findsOneWidget); // still stable, no crash.

    // 3) No give-up: the fourth attempt must schedule itself (capped delay).
    await _waitFor(() => controller.reconnectAttempts == 4, 30, tester);
    await _waitFor(() => controller.connectionAttempts == 4, 30, tester);
  });
}

Future<void> _waitFor(
  bool Function() condition,
  int seconds,
  WidgetTester tester,
) async {
  final deadline = DateTime.now().add(Duration(seconds: seconds));
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await tester.pump();
  }
  expect(condition(), isTrue, reason: 'condition not met in ${seconds}s');
}
