
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../screens/home_screen.dart';

class GameSound {
  static final AudioPlayer _buttonPlayer = AudioPlayer();
  static final AudioPlayer _dicePlayer = AudioPlayer();
  static final AudioPlayer _movePlayer = AudioPlayer();
  static final AudioPlayer _musicPlayer = AudioPlayer();

  static bool _musicStarted = false;
  static Future<void>? _configurationFuture;

  static final Set<AudioPlayer> _activeButtonPlayers = {};

  // Configure players only once.
  static Future<void> _configurePlayers() async {
    if (_configurationFuture != null) {
      return _configurationFuture!;
    }

    _configurationFuture = _setupPlayers();

    try {
      await _configurationFuture;
    } catch (_) {
      _configurationFuture = null;
      rethrow;
    }
  }

  static Future<void> _setupPlayers() async {
    final musicContext = AudioContext(
      android: const AudioContextAndroid(
        audioFocus: AndroidAudioFocus.none,
        usageType: AndroidUsageType.game,
        contentType: AndroidContentType.music,
      ),
    );

    final effectContext = AudioContext(
      android: const AudioContextAndroid(
        audioFocus: AndroidAudioFocus.none,
        usageType: AndroidUsageType.game,
        contentType: AndroidContentType.sonification,
      ),
    );

    await _musicPlayer.setAudioContext(musicContext);
    await _buttonPlayer.setAudioContext(effectContext);
    await _dicePlayer.setAudioContext(effectContext);
    await _movePlayer.setAudioContext(effectContext);

    await _musicPlayer.setReleaseMode(ReleaseMode.loop);
    await _musicPlayer.setVolume(0.3);
  }

  // Button click sound.
  // Works even when background music is OFF.
  static Future<void> buttonClick() async {
    final player = AudioPlayer();
    _activeButtonPlayers.add(player);

    try {
      await player.setReleaseMode(ReleaseMode.stop);

      player.onPlayerComplete.listen((_) async {
        _activeButtonPlayers.remove(player);
        await player.dispose();
      });

      await player.play(
        AssetSource('sounds/button_click.wav'),
        volume: 1.0,
      );
    } catch (e) {
      debugPrint('BUTTON SOUND ERROR: $e');
      _activeButtonPlayers.remove(player);
      await player.dispose();
    }
  }

  // Dice sound.
  // Works even when background music is OFF.
  static Future<void> diceRoll() async {
    await _playEffect(_dicePlayer, 'sounds/dice.mp3');
  }

  // Token movement sound.
  // Works even when background music is OFF.
  static Future<void> tokenMove() async {
    await _playEffect(_movePlayer, 'sounds/move.mp3');
  }

  // Play a game sound effect.
  static Future<void> _playEffect(
      AudioPlayer player,
      String asset,
      ) async {
    try {
      await _configurePlayers();
      await player.stop();

      await player.play(
        AssetSource(asset),
        volume: 0.8,
      );
    } catch (e) {
      debugPrint('Game sound error: $e');
    }
  }

  // Background music.
  // Controlled by the Sound switch in Settings.
  static Future<void> backgroundMusic() async {
    if (!appSoundEnabled.value || _musicStarted) {
      return;
    }

    try {
      await _configurePlayers();

      // Check again in case the user turned music OFF
      // while the players were being configured.
      if (!appSoundEnabled.value) return;

      await _musicPlayer.setReleaseMode(ReleaseMode.loop);

      await _musicPlayer.play(
        AssetSource('sounds/nel_giardino_dello_zar.ogg'),
        volume: 0.3,
      );

      _musicStarted = true;
    } catch (e) {
      _musicStarted = false;
      debugPrint('Background music error: $e');
    }
  }

  // Stop ONLY background music.
  // Button, dice and movement sounds remain enabled.
  static Future<void> stopBackgroundMusic() async {
    try {
      await _musicPlayer.stop();
    } catch (e) {
      debugPrint('Music stop error: $e');
    } finally {
      _musicStarted = false;
    }
  }

  // Stop all sounds only when explicitly required.
  static Future<void> stopAllSounds() async {
    try {
      await Future.wait([
        _musicPlayer.stop(),
        _buttonPlayer.stop(),
        _dicePlayer.stop(),
        _movePlayer.stop(),
        ..._activeButtonPlayers.map((player) => player.stop()),
      ]);
    } catch (e) {
      debugPrint('Stop sounds error: $e');
    } finally {
      _musicStarted = false;
    }
  }
}
