import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'player/player_manager.dart';
import 'player/mini_player.dart';
import 'player/full_player.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _tracksFuture;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  void _loadTracks() {
    setState(() {
      _tracksFuture = _fetchTracks();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchTracks() async {
    try {
      // Stáhneme tracky a seřadíme je od nejnovějších (podle created_at)
      final response = await supabase
          .from('tracks')
          .select()
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Chyba při stahování tracků: $e');
      return [];
    }
  }

  void _openFullPlayer() {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => FullPlayerScreen(
          onUpdateState: () => setState(() {}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const double bottomNavBarHeight = 85.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SOUNDMINE',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 3.0),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
      ),
      body: Stack(
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _tracksFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.deepOrangeAccent),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Chyba: ${snapshot.error}',
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                );
              }

              final tracks = snapshot.data ?? [];

              if (tracks.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Zatím tu nejsou žádné tracky.',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _loadTracks,
                        icon: const Icon(Icons.refresh, color: Colors.deepOrangeAccent),
                        label: const Text('Obnovit', style: TextStyle(color: Colors.deepOrangeAccent)),
                      ),
                    ],
                  ),
                );
              }

              // Přidáno RefreshIndicator pro tažení dolů
              return RefreshIndicator(
                color: Colors.deepOrangeAccent,
                backgroundColor: const Color(0xFF1E1E1E),
                onRefresh: () async {
                  _loadTracks();
                  await _tracksFuture;
                },
                child: ListView.builder(
                  padding: EdgeInsets.only(bottom: 90 + bottomNavBarHeight, top: 8),
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    final audioUrl = track['audio_url'] ?? '';
                    final isThisPlaying = SoundPlayerManager.isPlayingTrack(audioUrl);

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF181818),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isThisPlaying ? Colors.deepOrangeAccent.withOpacity(0.5) : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        onTap: () {
                          SoundPlayerManager.togglePlay(track, () {
                            setState(() {});
                          });
                        },
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF252525),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isThisPlaying ? Icons.graphic_eq : Icons.audiotrack,
                            color: Colors.deepOrangeAccent,
                          ),
                        ),
                        title: Text(
                          track['title'] ?? 'Neznámý track',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        subtitle: Text(
                          track['artist'] ?? 'Neznámý umělec',
                          style: TextStyle(color: Colors.grey[400], fontSize: 13),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            isThisPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: Colors.deepOrangeAccent,
                            size: 28,
                          ),
                          onPressed: () {
                            if (audioUrl.isNotEmpty) {
                              SoundPlayerManager.togglePlay(track, () {
                                setState(() {});
                              });
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // MiniPlayer plovoucí nad lištou
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MiniPlayerBar(
              onExpand: _openFullPlayer,
              onUpdateState: () => setState(() {}),
              bottomOffset: bottomNavBarHeight,
            ),
          ),
        ],
      ),
    );
  }
}