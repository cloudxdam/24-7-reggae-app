import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:reggae_24_7/features/radio/radio_audio_handler.dart';
import 'package:flutter/foundation.dart';

/// Controls playback of the station's live stream.
///
/// Created and disposed by the page that displays it.
class RadioPlayerController {
  final AudioPlayer _audioPlayer = AudioPlayer();

  // Owned by main() and registered with AudioService; tests create their own.
  final RadioAudioHandler _handler;

  // What the media session shows before the first ICY title
  static final MediaItem _baseItem = MediaItem(
    id: 'joint-radio-reggae',
    title: 'Joint Radio Reggae',
    album: 'Joint Radio Reggae',
    isLive: true,
  );

  static final Uri _defaultStationUri = Uri.parse(
    'https://jointil.com/stream-reggae',
  );

  // Tag the live source so system media controls identify the station.
  final Uri _stationUri;
  final AudioSource _radioSource;

  static const _offlineMessage = 'Stream unavailable';

  String? _lastError;

  // Reconnect policy: only while the user wants playback, and at most
  // three tries per tap. Delays back off so a dead stream is not hammered.
  bool _shouldBePlaying = false;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;

  // Joint Radio's FAQ caps third-party clients at one request per
  // minute per IP: never schedule two connection attempts closer
  // than this list's first entry.
  static const defaultRetryDelays = <Duration>[
    Duration(seconds: 60),
    Duration(seconds: 120),
    Duration(seconds: 240),
  ];

  final List<Duration> _retryDelays;

  @visibleForTesting
  int get reconnectAttempts => _reconnectAttempt;

  final StreamController<String?> _errorController =
      StreamController<String?>.broadcast();

  StreamSubscription<PlayerException>? _errorSubscription;
  StreamSubscription<IcyMetadata?>? _icySubscription;

  RadioPlayerController({
    RadioAudioHandler? handler,
    Uri? stationUri,
    List<Duration>? retryDelays,
  }) : _retryDelays = retryDelays ?? defaultRetryDelays,
       _stationUri = stationUri ?? _defaultStationUri,
       _radioSource = AudioSource.uri(
         stationUri ?? _defaultStationUri,
         tag: _baseItem,
       ),
       _handler = handler ?? RadioAudioHandler() {
    _handler.attachPlayer(_audioPlayer);
    _handler.mediaItem.add(_baseItem);
    _errorSubscription = _audioPlayer.errorStream.listen((error) {
      debugPrint('audio error: code=${error.code} msg=${error.message}');
      _onPlayerError();
    });
    _icySubscription = _audioPlayer.icyMetadataStream.listen(_onIcyMetadata);
  }

  void _onIcyMetadata(IcyMetadata? metadata) {
    final raw = metadata?.info?.title;
    if (raw == null || raw.isEmpty) return;

    final (artist, title) = parseIcyTitle(raw);

    _handler.mediaItem.add(_baseItem.copyWith(title: title, artist: artist));
  }

  bool get isPlaying => _audioPlayer.playing;

  Stream<bool> get playingStream => _audioPlayer.playingStream;

  // Expose a title string without exposing the plugin ICY type to the page.
  Stream<String?> get trackTitleStream =>
      _audioPlayer.icyMetadataStream.map((metadata) => metadata?.info?.title);

  /// Splits an ICY title such as `'Bob Marley - Could You Be Loved - Live'`
  /// into artist and title, cutting only at the first separator.
  ///
  /// Returns `(null, raw)` when the station sends no artist.
  static (String?, String) parseIcyTitle(String raw) {
    final separator = raw.indexOf(' - ');
    if (separator <= 0) return (null, raw);
    return (
      raw.substring(0, separator).trim(),
      raw.substring(separator + 3).trim(),
    );
  }

  String? get currentError => _lastError;
  Stream<String?> get errorStream => _errorController.stream;

  void _setError(String? message) {
    if (_lastError == message) return;
    _lastError = message;
    _errorController.add(message);
  }

  // A live stream must reconnect with a fresh source: the old one may hold
  // a dead connection. Same station, new instance.
  AudioSource _freshSource() => AudioSource.uri(_stationUri, tag: _baseItem);

  void _onPlayerError() {
    _setError(_offlineMessage);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_shouldBePlaying) return;
    // One failure episode schedules one retry: the error stream and the
    // setAudioSource catch can both report the same dead source.
    if (_reconnectTimer != null) return;
    if (_reconnectAttempt >= _retryDelays.length) {
      debugPrint('reconnect gave up after $_reconnectAttempt attempts');
      return;
    }
    final delay = _retryDelays[_reconnectAttempt++];
    debugPrint('reconnect attempt $_reconnectAttempt/3 in ${delay.inSeconds}s');
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      _retryPlayback();
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _retryPlayback() async {
    if (!_shouldBePlaying) return;
    try {
      await _audioPlayer.setAudioSource(_freshSource());
      _setError(null); // source loaded → stream reachable again
      _reconnectAttempt = 0;
      // Do not await: a live stream Future completes when playback stops or pauses.
      _audioPlayer.play();
    } on PlayerException {
      _onPlayerError();
    }
  }

  Future<void> togglePlayback() async {
    if (_audioPlayer.playing && _lastError == null) {
      _shouldBePlaying = false;
      _cancelReconnect();
      await _audioPlayer.pause();
      return;
    }

    // Capture before _setError(null) clears it below.
    final recovering = _lastError != null;
    _shouldBePlaying = true;
    _reconnectAttempt = 0;
    _cancelReconnect();
    _setError(null);

    try {
      if (_audioPlayer.audioSource == null || recovering) {
        await _audioPlayer.setAudioSource(
          recovering ? _freshSource() : _radioSource,
        );
      }

      // Do not await: a live stream Future completes when playback stops or pauses.
      _audioPlayer.play();
    } on PlayerException {
      _onPlayerError();
    }
  }

  Future<void> dispose() async {
    _shouldBePlaying = false;
    _cancelReconnect();
    await _errorSubscription?.cancel();
    await _errorController.close();
    await _icySubscription?.cancel();
    await _audioPlayer.dispose();
  }
}
