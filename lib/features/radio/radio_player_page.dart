import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:reggae_24_7/features/radio/radio_player_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class RadioPlayerPage extends StatefulWidget {
  const RadioPlayerPage({super.key, this.controller});

  final RadioPlayerController? controller;

  @override
  State<RadioPlayerPage> createState() => _RadioPlayerPageState();
}

class _RadioPlayerPageState extends State<RadioPlayerPage> {
  late final RadioPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? RadioPlayerController();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the player changes, including after notification actions.
    return StreamBuilder<String?>(
      stream: _controller.errorStream,
      initialData: _controller.currentError,
      builder: (context, errorSnap) {
        final error = errorSnap.data;
        return StreamBuilder<bool>(
          stream: _controller.playingStream,
          initialData: _controller.isPlaying,
          builder: (context, snapshot) {
            final isPlaying = snapshot.data ?? false;
            const goldColor = Color(0xFFD2AA63);

            return StreamBuilder<RadioConnectionState>(
              stream: _controller.connectionStateStream,
              initialData: _controller.currentConnectionState,
              builder: (context, stateSnap) {
                final connectionState =
                    stateSnap.data ?? const ConnectionIdle();
                final buttonEnabled = connectionState is ConnectionIdle;
                return Scaffold(
                  body: SafeArea(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 96),
                            child: Text(
                              '24-7 Reggae',
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(
                                    color: goldColor,
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ),

                        Center(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFD92B2B),
                                  Color(0xFFF5C518),
                                  Color(0xFF00873E),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                  spreadRadius: 8,
                                  offset: Offset.zero,
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: buttonEnabled
                                  ? _controller.togglePlayback
                                  : null,
                              tooltip: isPlaying ? 'pause' : 'play',
                              iconSize: 100,
                              padding: const EdgeInsets.all(16),
                              color: Colors.black,
                              icon: Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                              ),
                            ),
                          ),
                        ),

                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Badge(
                                  backgroundColor: error != null
                                      ? const Color(0xFFF5A623)
                                      : isPlaying
                                      ? const Color(0xFFDA121A)
                                      : Theme.of(context)
                                            .colorScheme
                                            .secondaryContainer,
                                  textColor: error != null
                                      ? Colors.black
                                      : isPlaying
                                      ? Colors.white
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer,
                                  textStyle: Theme.of(context)
                                      .textTheme
                                      .labelLarge,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  label: SizedBox(
                                    width: 64,
                                    child: Text(
                                      error != null
                                          ? 'OFFLINE'
                                          : (isPlaying ? 'LIVE' : 'PAUSED'),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),

                                SizedBox(
                                  height: 20,
                                  child: Center(
                                    child: Text(
                                      switch (connectionState) {
                                        Connecting() => 'Connecting…',
                                        Reconnecting() => 'Reconnecting…',
                                        ConnectionIdle() => '',
                                      },
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                                StreamBuilder<String?>(
                                  stream: _controller.trackTitleStream,
                                  builder: (context, snapshot) {
                                    // The station sends ICY track titles; fall back to a state label while
                                    // they load or when the platform does not parse them.
                                    final trackTitle = snapshot.data;
                                    final String displayText;
                                    if (error != null) {
                                      displayText = error;
                                    } else if (!isPlaying) {
                                      displayText = 'Live reggae radio';
                                    } else if (trackTitle != null) {
                                      displayText = trackTitle;
                                    } else {
                                      displayText = 'Now playing';
                                    }
                                    final trackStyle = Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: goldColor,
                                          fontSize: 24,
                                        );
                                    final lineHeight =
                                        trackStyle?.height ?? 1.5;
                                    final fontSize = trackStyle?.fontSize ?? 24;
                                    final textScaler = MediaQuery.textScalerOf(
                                      context,
                                    );
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),

                                      child: SizedBox(
                                        height: textScaler.scale(
                                          fontSize * lineHeight * 2,
                                        ),
                                        child: Align(
                                          alignment: Alignment.topCenter,
                                          child: Text(
                                            displayText,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: trackStyle,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 48),
                                InkWell(
                                  onTap: () => launchUrl(
                                    Uri.parse(
                                      'https://www.jointil.com/joint-radio-reggae/',
                                    ),
                                    mode: LaunchMode.externalApplication,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      'by Joint Radio Reggae',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }
}
