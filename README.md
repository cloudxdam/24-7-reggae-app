# 24-7 Reggae

A simple multi-platform radio player for listening to **Joint Radio Reggae**. Personal project, and my first app built with Flutter and Dart.

<p align="center">
  <img src="assets/images/screenshot.jpeg" width="360" alt="24-7 Reggae player">
</p>

## Download

Prebuilt binaries are attached to every [release](https://github.com/cloudxdam/24-7-reggae-app/releases):

| Platform | Asset |
| --- | --- |
| Android | `reggae-24-7.apk` |
| Linux (x64) | `reggae-24-7-linux-x64.tar.gz` |
| Windows (x64) | `reggae-24-7-windows-x64.zip` |
| Web | `reggae-24-7-web.zip` (static site, serve anywhere) |

## Features

- Play and pause the live stream, with a LIVE / PAUSED status.
- Connection status (`Connecting…` / `Reconnecting…`) and automatic retry.
- Background playback on Android with media notification controls.
- MPRIS media controls on Linux (sound applet, media keys).
- Track title from the stream's ICY metadata when the platform supports it.

## Platform notes

| Platform | Playback | OS media controls | ICY metadata |
| --- | --- | --- | --- |
| Android | yes | notification | yes |
| Linux | yes (`media_kit`) | MPRIS | no |
| Windows | yes (`media_kit`) | no | no |
| Web | yes | browser tab only | no |

`just_audio` only exposes ICY metadata on Android, iOS and macOS. Elsewhere the app shows a generic “Now playing” label.

## Stream etiquette

The station allows **one connection request per minute per IP**. The app respects it: retries back off at 60 s, 120 s and 240 s (capped), and pause/resume never re-requests the stream.

## Stream

The app uses Joint Radio's official integration URL:

<https://jointil.com/stream-reggae>

The URL is listed in the [official Joint Radio streams repository](https://github.com/JointRadio/joint-radio-streams), which permits using its streams in apps. Its stated condition is to display the station's full name, **Joint Radio Reggae**, wherever the stream is played.

## Tech stack

- [Flutter](https://flutter.dev/) / [Dart](https://dart.dev/)
- [`just_audio`](https://pub.dev/packages/just_audio) — stream playback and ICY metadata
- [`audio_service`](https://pub.dev/packages/audio_service) — background audio and media notification
- [`audio_service_mpris`](https://pub.dev/packages/audio_service_mpris) — MPRIS controls on Linux
- [`just_audio_media_kit`](https://pub.dev/packages/just_audio_media_kit) — `just_audio` backend for Linux and Windows

## Development

Requires Flutter 3.50.0. Check your setup with `flutter doctor -v`, then:

```bash
flutter pub get
flutter run -d <device>
```

`flutter devices` lists available targets. Linux builds additionally need:

```bash
sudo apt install -y cmake ninja-build clang libgtk-3-dev
```

## Tests

```bash
flutter analyze
flutter test
```

Device tests (rate-limit / reconnection flow):

```bash
flutter test -d <device> integration_test/reconnect_test.dart
```

CI runs format checks, `flutter analyze` and `flutter test` on every PR, plus a Windows build on every push to `main`.

## Release

Push a `v*` tag and the release workflow builds and attaches the four assets:

```bash
git tag v1.0.0
git push origin v1.0.0
```

Out of scope for now: other stations, podcasts, schedules, news.
