// lib/features/player/full_player.dart
import 'package:flutter/material.dart';
import 'player_manager.dart';

class FullPlayerScreen extends StatefulWidget {
  final VoidCallback onUpdateState;
  const FullPlayerScreen({super.key, required this.onUpdateState});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> {
  bool _isSeeking = false;
  double _sliderValue = 0.0;

  @override
  void initState() {
    super.initState();
    // Zaregistrujeme se k odběru změn přehrávače
    SoundPlayerManager.addListener(_playerListener);
  }

  @override
  void dispose() {
    // Odregistrujeme listener při zavření obrazovky
    SoundPlayerManager.removeListener(_playerListener);
    super.dispose();
  }

  void _playerListener() {
    if (mounted) {
      setState(() {});
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final track = SoundPlayerManager.currentTrack;
    final position = SoundPlayerManager.position;
    final duration = SoundPlayerManager.duration;

    final double maxDuration = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final double currentSliderVal = _isSeeking
        ? _sliderValue
        : position.inMilliseconds.clamp(0.0, maxDuration).toDouble();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'NÝNÍ HRAJE',
          style: TextStyle(fontSize: 12, letterSpacing: 2.0, fontWeight: FontWeight.bold, color: Colors.grey),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1F1F1F), Color(0xFF0D0D0D)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(32.0),
                  border: Border.all(color: Colors.deepOrangeAccent.withValues(alpha: 0.4), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.deepOrangeAccent.withValues(alpha: 0.2),
                      blurRadius: 50,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.graphic_eq_rounded,
                  size: 120,
                  color: Colors.deepOrangeAccent,
                ),
              ),
              const SizedBox(height: 40),
              Text(
                track?['title'] ?? 'Neznámý track',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                track?['artist'] ?? 'Neznámý umělec',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.deepOrangeAccent.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 30),
              Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Colors.deepOrangeAccent,
                      inactiveTrackColor: Colors.grey[800],
                      thumbColor: Colors.deepOrangeAccent,
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    ),
                    child: Slider(
                      min: 0.0,
                      max: maxDuration,
                      value: currentSliderVal,
                      onChangeStart: (value) {
                        setState(() {
                          _isSeeking = true;
                          _sliderValue = value;
                        });
                      },
                      onChanged: (value) {
                        setState(() {
                          _sliderValue = value;
                        });
                      },
                      onChangeEnd: (value) async {
                        final newPosition = Duration(milliseconds: value.toInt());
                        await SoundPlayerManager.seek(newPosition);
                        setState(() {
                          _isSeeking = false;
                        });
                        widget.onUpdateState();
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatDuration(_isSeeking ? Duration(milliseconds: _sliderValue.toInt()) : position), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(_formatDuration(duration), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: SoundPlayerManager.isShuffling ? Colors.deepOrangeAccent : Colors.grey,
                      size: 24,
                    ),
                    onPressed: () {
                      SoundPlayerManager.toggleShuffle();
                    },
                  ),
                  IconButton(
                    iconSize: 36,
                    color: Colors.white,
                    icon: const Icon(Icons.skip_previous_rounded),
                    onPressed: () {
                      SoundPlayerManager.playPrevious(() {
                        widget.onUpdateState();
                      });
                    },
                  ),
                  IconButton(
                    iconSize: 72,
                    color: Colors.deepOrangeAccent,
                    icon: Icon(
                      SoundPlayerManager.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                    ),
                    onPressed: () {
                      if (track != null) {
                        SoundPlayerManager.togglePlay(track, () {
                          widget.onUpdateState();
                        });
                      }
                    },
                  ),
                  IconButton(
                    iconSize: 36,
                    color: Colors.white,
                    icon: const Icon(Icons.skip_next_rounded),
                    onPressed: () {
                      SoundPlayerManager.playNext(() {
                        widget.onUpdateState();
                      });
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: SoundPlayerManager.isLooping ? Colors.deepOrangeAccent : Colors.grey,
                      size: 24,
                    ),
                    onPressed: () {
                      SoundPlayerManager.toggleLoop();
                    },
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}