import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reggae_24_7/app.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';
import 'package:reggae_24_7/features/radio/radio_player_page.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _FakeUrlLauncher extends UrlLauncherPlatform {
  String? launchedUrl;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launch(
    String url, {
    required bool useSafariVC,
    required bool useWebView,
    required bool enableJavaScript,
    required bool enableDomStorage,
    required bool universalLinksOnly,
    required Map<String, String> headers,
    String? webOnlyWindowName,
  }) async {
    launchedUrl = url;
    return true;
  }
}

class _FailingController extends RadioPlayerController {
  @override
  String? get currentError => 'Stream unavailable';

  @override
  Stream<String?> get errorStream => const Stream.empty();
}

class _ReconnectingController extends RadioPlayerController {
  @override
  String? get currentError => 'Stream unavailable';

  @override
  Stream<String?> get errorStream => const Stream.empty();

  @override
  RadioConnectionState get currentConnectionState => const Reconnecting();

  @override
  Stream<RadioConnectionState> get connectionStateStream =>
      const Stream.empty();
}

class _ConnectingController extends RadioPlayerController {
  @override
  RadioConnectionState get currentConnectionState => const Connecting();

  @override
  Stream<RadioConnectionState> get connectionStateStream =>
      const Stream.empty();
}

void main() {
  testWidgets('shows the station paused on launch', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('24-7 Reggae'), findsOneWidget);
    expect(find.text('by Joint Radio Reggae'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('Live reggae radio'), findsOneWidget);
    expect(find.text('Now playing'), findsNothing);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.pause), findsNothing);
  });

  testWidgets('shows the offline state when the stream fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: RadioPlayerPage(controller: _FailingController())),
    );

    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Stream unavailable'), findsOneWidget);
  });

  group('parseIcyTitle', () {
    test('cuts at the first separator only', () {
      expect(
        RadioPlayerController.parseIcyTitle(
          'Bob Marley - Could You Be Loved - Live',
        ),
        ('Bob Marley', 'Could You Be Loved - Live'),
      );
    });

    test('keeps the whole title when there is no artist', () {
      expect(RadioPlayerController.parseIcyTitle('Solo título'), (
        null,
        'Solo título',
      ));
    });
  });

  testWidgets('OFFLINE shows Reconnecting and disables the button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: RadioPlayerPage(controller: _ReconnectingController())),
    );
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Stream unavailable'), findsOneWidget);
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });

  testWidgets('Connecting shows status, keeps title, disables button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: RadioPlayerPage(controller: _ConnectingController())),
    );
    expect(find.text('Connecting…'), findsOneWidget);
    expect(
      find.text('Live reggae radio'),
      findsOneWidget,
    ); // invariante intacto
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });

  testWidgets('tapping the station credit opens the station page', (
    tester,
  ) async {
    final launcher = _FakeUrlLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);

    await tester.pumpWidget(
      MaterialApp(home: RadioPlayerPage(controller: _ConnectingController())),
    );
    await tester.tap(find.text('by Joint Radio Reggae'));
    await tester.pumpAndSettle();

    expect(launcher.launchedUrl, 'https://www.jointil.com/joint-radio-reggae/');
  });
}
