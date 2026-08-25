import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'player/player_manager.dart';
import 'player/mini_player.dart';
import 'player/full_player.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;

  // Funkce pro vyhledávání v Supabase tabulce 'tracks' (hledá podle názvu nebo interpreta)
  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await supabase
          .from('tracks')
          .select()
          .or('title.ilike.%$query%,artist.ilike.%$query%')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _searchResults = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double bottomNavBarHeight = 85.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text(
          'VYHLEDÁVÁNÍ',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2.0),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, bottomNavBarHeight),
        child: Column(
          children: [
            // Vyhledávací pole
            TextField(
              controller: _searchController,
              onChanged: _performSearch,
              style: const TextStyle(color: Colors.white),
              cursorColor: Colors.deepOrangeAccent,
              decoration: InputDecoration(
                hintText: 'Hledat track nebo interpreta...',
                hintStyle: TextStyle(color: Colors.grey[600]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                    _performSearch('');
                  },
                )
                    : null,
                filled: true,
                fillColor: const Color(0xFF181818),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Colors.deepOrangeAccent, width: 1),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Výsledky hledání
            Expanded(
              child: _isLoading
                  ? const Center(
                child: CircularProgressIndicator(color: Colors.deepOrangeAccent),
              )
                  : _searchResults.isEmpty
                  ? Center(
                child: Text(
                  _searchController.text.isEmpty
                      ? 'Začni psát pro vyhledávání tracků...'
                      : 'Žádné výsledky nenalezeny.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              )
                  : ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final track = _searchResults[index];
                  final audioUrl = track['audio_url'] ?? '';
                  final isThisPlaying = SoundPlayerManager.isPlayingTrack(audioUrl);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF181818),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      onTap: () {
                        SoundPlayerManager.togglePlay(track, () {
                          setState(() {});
                        });
                      },
                      leading: Icon(
                        isThisPlaying ? Icons.graphic_eq : Icons.audiotrack,
                        color: Colors.deepOrangeAccent,
                      ),
                      title: Text(
                        track['title'] ?? 'Bez názvu',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        track['artist'] ?? 'Neznámý',
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                      ),
                      trailing: Icon(
                        isThisPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                        color: Colors.deepOrangeAccent,
                        size: 28,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}