import 'package:audioplayers/audioplayers.dart';

class SoundFx {
  SoundFx._();

  static final SoundFx instance = SoundFx._();

  bool enabled = true;
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _eventPlayer;

  Future<void> _play(AudioPlayer Function() getPlayer, String assetPath) async {
    if (!enabled) return;
    try {
      final player = getPlayer();
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (_) {
      // Ignore in headless test environments or if audio device is unavailable.
    }
  }

  AudioPlayer _getSfxPlayer() =>
      _sfxPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  AudioPlayer _getEventPlayer() =>
      _eventPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  void playEscape() => _play(_getSfxPlayer, 'sfx/escape.wav');

  void playBlocked() => _play(_getSfxPlayer, 'sfx/blocked.wav');

  void playWin() => _play(_getEventPlayer, 'sfx/win.wav');

  void playGameOver() => _play(_getEventPlayer, 'sfx/game_over.wav');
}
