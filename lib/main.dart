import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'features/main_shell.dart';
import 'features/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConstants.url,
    anonKey: SupabaseConstants.anonKey,
  );

  runApp(const SoundMineApp());
}

class SoundMineApp extends StatelessWidget {
  const SoundMineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SoundMine',
      debugShowCheckedModeBanner: false,
      theme: SoundMineTheme.darkTheme,
      // Sledujeme stav přihlášení v reálném čase pomocí StreamBuilderu
      home: StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          // Pokud se stav zrovna načítá, ukážeme elegantní načítací obrazovku v barvách appky
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF0A0A0A),
              body: Center(
                child: CircularProgressIndicator(color: Colors.deepOrangeAccent),
              ),
            );
          }

          // Získáme aktuální session z eventu nebo klienta
          final session = snapshot.data?.session ?? Supabase.instance.client.auth.currentSession;

          // Pokud session existuje -> uživatel je přihlášený, pustíme ho do MainShell
          if (session != null) {
            return const MainShell();
          } else {
            // Jinak ukážeme přihlašovací obrazovku
            return const AuthScreen();
          }
        },
      ),
    );
  }
}