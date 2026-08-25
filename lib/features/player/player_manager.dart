// lib/features/player/player_manager.dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class SoundPlayerManager {
  static final AudioPlayer _audioPlayer = AudioPlayer();
  static String? _currentPlayingUrl;
  static Map<String, dynamic>? _currentTrack;
  static bool _isPlaying = false;

  // Fronta skladeb a aktuální pozice ve frontě
  static List<Map<String, dynamic>> _playlist = [];
  static int _currentIndex = 0;

  // Nastavení přehrávání
  static bool _isLooping = false;
  static bool _isShuffling = false;

  // Pozice a celková délka pro posuvník
  static Duration _duration = Duration.zero;
  static Duration _position = Duration.zero;

  static final List<VoidCallback> _listeners = [];

  // Inicializace posluchačů audioplayeru (podporuje i volitelný callback pro zpětnou kompatibilitu)
  static void init([VoidCallback? onUpdate]) {
    if (onUpdate != null) {
      addListener(onUpdate);
    }

    _audioPlayer.onDurationChanged.listen((newDuration) {
      _duration = newDuration;
      _notifyListeners();
    });

    _audioPlayer.onPositionChanged.listen((newPosition) {
      _position = newPosition;
      _notifyListeners();
    });

    _audioPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      _notifyListeners();
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (_isLooping) {
        _audioPlayer.seek(Duration.zero);
        _audioPlayer.resume();
      } else {
        playNext(() {});
      }
    });
  }

  // Registrace posluchače pro widgety
  static void addListener(VoidCallback listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  static void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  static void _notifyListeners() {
    for (var listener in _listeners) {
      listener();
    }
  }

  // Zpětně doplňená metoda pro kontrolu, zda daná URL zrovna hraje
  static bool isPlayingTrack(String url) {
    if (_currentPlayingUrl == null) return false;
    // Oříznutí pro přesné porovnání
    final cleanCurrent = _currentPlayingUrl!.trim();
    final cleanTarget = url.trim();
    return cleanCurrent == cleanTarget && _isPlaying;
  }

  static Map<String, dynamic>? get currentTrack => _currentTrack;
  static bool get isPlaying => _isPlaying;
  static Duration get duration => _duration;
  static Duration get position => _position;
  static bool get isLooping => _isLooping;
  static bool get isShuffling => _isShuffling;

  static void setPlaylist(List<Map<String, dynamic>> tracks, {int initialIndex = 0}) {
    _playlist = List.from(tracks);
    _currentIndex = initialIndex;
  }

  static Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  static void toggleLoop() {
    _isLooping = !_isLooping;
    _notifyListeners();
  }

  static void toggleShuffle() {
    _isShuffling = !_isShuffling;
    _notifyListeners();
  }

  // Přehrát další skladbu ve frontě
  static Future<void> playNext(VoidCallback onUpdate) async {
    if (_playlist.isEmpty) return;

    if (_isShuffling) {
      _currentIndex = DateTime.now().millisecondsSinceEpoch % _playlist.length;
    } else {
      _currentIndex = (_currentIndex + 1) % _playlist.length;
    }

    final nextTrack = _playlist[_currentIndex];
    await togglePlay(nextTrack, onUpdate, forcePlay: true);
  }

  // Přehrát předchozí skladbu ve frontě
  static Future<void> playPrevious(VoidCallback onUpdate) async {
    if (_playlist.isEmpty) return;

    _currentIndex = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    final prevTrack = _playlist[_currentIndex];
    await togglePlay(prevTrack, onUpdate, forcePlay: true);
  }

  // Hlavní spouštěč / pozastavovač skladby
  static Future<void> togglePlay(dynamic trackInput, VoidCallback onUpdate, {bool forcePlay = false}) async {
    try {
      String rawUrl = '';
      Map<String, dynamic>? trackMap;

      if (trackInput is Map<String, dynamic>) {
        trackMap = trackInput;
        rawUrl = trackMap['audio_url'] ?? '';
      } else if (trackInput is String) {
        rawUrl = trackInput;
        trackMap = {'title': 'Neznámý track', 'artist': 'Neznámý umělec', 'audio_url': rawUrl};
      }

      // Pokud playlist je prázdný, vytvoříme jednopoložkový
      if (_playlist.isEmpty && trackMap != null) {
        _playlist = [trackMap];
        _currentIndex = 0;
      }

      String url = rawUrl.trim();
      if (url.contains('https://')) {
        final startIndex = url.indexOf('https://');
        int endIndex = url.length;
        for (int i = startIndex; i < url.length; i++) {
          if (url[i] == ')' || url[i] == ']' || url[i] == ' ' || url[i] == '\n') {
            endIndex = i;
            break;
          }
        }
        url = url.substring(startIndex, endIndex);
      }

      if (trackMap != null) {
        final foundIndex = _playlist.indexWhere((t) => (t['audio_url'] ?? '').toString().contains(url));
        if (foundIndex != -1) {
          _currentIndex = foundIndex;
        }
      }

      if (_currentPlayingUrl == url && _isPlaying && !forcePlay) {
        await _audioPlayer.pause();
      } else if (_currentPlayingUrl == url && !_isPlaying && !forcePlay) {
        await _audioPlayer.resume();
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(url));
        _currentPlayingUrl = url;
        _currentTrack = trackMap;
      }
      onUpdate();
      _notifyListeners();
    } catch (e) {
      print('Chyba při přehrávání: $e');
    }
  }

  static Future<void> stop(VoidCallback onUpdate) async {
    await _audioPlayer.stop();
    _isPlaying = false;
    _currentPlayingUrl = null;
    onUpdate();
    _notifyListeners();
  }
}