// lib/features/player/mini_player.dart
import 'package:flutter/material.dart';
import 'player_manager.dart';

class MiniPlayerBar extends StatelessWidget {
  final VoidCallback onExpand;
  final VoidCallback onUpdateState;
  final double bottomOffset;

  const MiniPlayerBar({
    super.key,
    required this.onExpand,
    required this.onUpdateState,
    this.bottomOffset = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    SoundPlayerManager.init(onUpdateState);

    final track = SoundPlayerManager.currentTrack;
    if (track == null || SoundPlayerManager.currentTrack == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottomOffset + 8, left: 24, right: 24),
      child: GestureDetector(
        onTap: onExpand,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.deepOrangeAccent.withValues(alpha: 0.4), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.deepOrangeAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.music_note, color: Colors.deepOrangeAccent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      track['title'] ?? 'Bez názvu',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      track['artist'] ?? 'Neznámý umělec',
                      style: TextStyle(color: Colors.grey[400], fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  SoundPlayerManager.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                onPressed: () {
                  SoundPlayerManager.togglePlay(track, onUpdateState);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}