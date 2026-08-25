import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'player/player_manager.dart';
import 'settings.dart';
import 'upload.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _myTracks = [];
  bool _isLoading = true;
  String _username = 'Načítám...'; // <- Proměnná pro přezdívku

  @override
  void initState() {
    super.initState();
    _loadProfileData(); // <- Načte přezdívku i tracky najednou
  }

  // Načtení přezdívky z metadat uživatele a seznamu tracků
  Future<void> _loadProfileData() async {
    await Future.wait([
      _fetchUsername(),
      _fetchMyTracks(),
    ]);
  }

  // Stažení přezdívky aktuálního uživatele přímo z Auth metadat
  Future<void> _fetchUsername() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Opraveno: userMetadata místo user_metadata (bez podtržítka)
      final metadata = user.userMetadata;
      final metadataUsername = metadata?['username'];

      if (mounted) {
        setState(() {
          _username = metadataUsername?.toString().isNotEmpty == true
              ? metadataUsername.toString()
              : 'Umělec';
        });
      }
    } catch (e) {
      print("Chyba při načítání přezdívky: $e");
      if (mounted) {
        setState(() {
          _username = 'Umělec';
        });
      }
    }
  }

  Future<void> _fetchMyTracks() async {
    try {
      setState(() => _isLoading = true);

      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Pokud chceš filtrovat tracky jen pro přihlášeného uživatele, odkomentuj .eq('user_id', user.id)
      final response = await supabase
          .from('tracks')
          .select()
      // .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _myTracks = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteTrack(String trackId, String audioUrl) async {
    try {
      await supabase.from('tracks').delete().eq('id', trackId);

      setState(() {
        _myTracks.removeWhere((track) => track['id'] == trackId);
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track byl smazán'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chyba při mazání: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    const double bottomNavBarHeight = 85.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text(
          'MŮJ PROFIL',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2.0),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            tooltip: 'Odhlásit se',
            onPressed: () async {
              await supabase.auth.signOut();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: Colors.white70),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: Colors.deepOrangeAccent,
        backgroundColor: const Color(0xFF1E1E1E),
        onRefresh: _loadProfileData,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 90 + bottomNavBarHeight),
          children: [
            // Karta s informacemi o uživateli (zde se dynamicky vypisuje přezdívka)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF181818),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.deepOrangeAccent.withValues(alpha: 0.3), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.deepOrangeAccent.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Colors.deepOrangeAccent, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _username, // <- Tady se teď ukáže reálná přezdívka z metadat
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? 'Neznámý e-mail',
                          style: TextStyle(color: Colors.grey[400], fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tlačítko pro nahrání nového tracku
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrangeAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text(
                  'NAHRÁT NOVÝ TRACK',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.0),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const UploadScreen()),
                  ).then((_) => _loadProfileData());
                },
              ),
            ),
            const SizedBox(height: 30),

            const Text(
              'SPRÁVA MÝCH TRACKŮ',
              style: TextStyle(color: Colors.grey, fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            _isLoading
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(color: Colors.deepOrangeAccent),
              ),
            )
                : _myTracks.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: Text('Zatím nemáš nahrané žádné tracky.', style: TextStyle(color: Colors.grey)),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _myTracks.length,
              itemBuilder: (context, index) {
                final track = _myTracks[index];
                final audioUrl = track['audio_url'] ?? '';
                final isThisPlaying = SoundPlayerManager.isPlayingTrack(audioUrl);
                final trackId = track['id']?.toString() ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF181818),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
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
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                        onPressed: () {
                          if (trackId.isNotEmpty) {
                            _deleteTrack(trackId, audioUrl);
                          }
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}