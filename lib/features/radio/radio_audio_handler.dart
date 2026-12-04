import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import 'dart:async';

// Bridges the shared player to the system media session.
class RadioAudioHandler extends BaseAudioHandler {
  AudioPlayer? _player;

  // True between stop() and the next play(): trailing player events
  // must not overwrite the explicit idle state emitted on stop.
  bool _stopped = false;

  // Set by the controller: notification buttons must also steer the
  // reconnect policy — retries never give up, so an external pause
  // has to cancel them or playback would come back on its own.
  void Function()? onPlay;
  void Function()? onPause;
  void Function()? onStop;

  @override
  Future<void> play() async {
    onPlay?.call();
    await _player?.play();
  }

  @override
  Future<void> pause() async {
    onPause?.call();
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    onStop?.call();
    _stopped = true;
    await _player?.stop();
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.idle,
        controls: [MediaControl.play, MediaControl.stop],
        androidCompactActionIndices: const [0, 1],
      ),
    );
  }

  StreamSubscription<PlaybackEvent>? _stateSubscription;

  /// Wire [player] so the system media session can follow it.
  ///
  /// Called by the controller once it has created its player.
  /// Replaces any player attached before (the page can be recreated).
  void attachPlayer(AudioPlayer player) {
    if (identical(_player, player)) return;
    _stateSubscription?.cancel();
    _player = player;
    _stateSubscription = player.playbackEventStream.listen(_broadcastState);
  }

  /// Mirror the player onto [playbackState] so the notification knows what
  /// to show and wich buttons to enable.
  void _broadcastState(PlaybackEvent event) {
    final playing = _player?.playing ?? false;
    if (_stopped && !playing) return;
    if (playing) _stopped = false;
    playbackState.add(
      playbackState.value.copyWith(
        playing: playing,
        processingState: event.errorCode != null
            ? AudioProcessingState.error
            : switch (event.processingState) {
                ProcessingState.idle => AudioProcessingState.loading,
                ProcessingState.loading => AudioProcessingState.loading,
                ProcessingState.buffering => AudioProcessingState.buffering,
                ProcessingState.ready => AudioProcessingState.ready,
                ProcessingState.completed => AudioProcessingState.completed,
              },
        controls: [
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0, 1],
      ),
    );
  }
}
