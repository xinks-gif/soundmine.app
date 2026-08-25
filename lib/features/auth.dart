import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController(); // <- Nový ovladač pro potvrzení hesla
  final _usernameController = TextEditingController();

  bool _isLoginMode = true;
  bool _authLoading = false;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose(); // <- Úklid paměti pro potvrzení hesla
    _usernameController.dispose();
    super.dispose();
  }

  // Pomocná metoda pro kontrolu, zda se hesla shodují
  bool get _passwordsMatch =>
      _passwordController.text.isNotEmpty &&
          _passwordController.text == _confirmPasswordController.text;

  Future<void> _authenticate() async {
    final email = _emailController.text.trim().replaceAll(' ', '');
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    final username = _usernameController.text.trim();

    // Základní validace
    if (email.isEmpty || password.isEmpty || (!_isLoginMode && (username.isEmpty || confirmPassword.isEmpty))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vyplň všechna povinná pole (včetně přezdívky a hesla)'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Kontrola shody hesel při registraci
    if (!_isLoginMode && password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zadaná hesla se neshodují!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      setState(() => _authLoading = true);

      if (_isLoginMode) {
        // Přihlášení uživatele
        final response = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );

        print("Úspěšně přihlášen: ${response.user?.email}");
      } else {
        // 1. Registrace nového uživatele v Supabase Auth s předáním přezdívky do metadat
        final response = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'username': username},
          emailRedirectTo: 'io.supabase.soundmine://login-callback/',
        );

        // 2. Uložení uživatele a přezdívky rovnou do tabulky 'profiles' v databázi
        final user = response.user;
        if (user != null) {
          await supabase.from('profiles').insert({
            'id': user.id,
            'username': username,
          });
        }

        if (!mounted) return;

        // Dialog po úspěšné registraci
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF181818),
            title: const Text('Registrace úspěšná!', style: TextStyle(color: Colors.white)),
            content: const Text(
              'Účet byl vytvořen a přezdívka uložena do databáze. Můžeš se rovnou přihlásit.',
              style: TextStyle(color: Colors.grey),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _isLoginMode = true);
                },
                child: const Text('OK', style: TextStyle(color: Colors.deepOrangeAccent)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      print("CHYBA AUTH: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chyba: $e'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: Text(
          _isLoginMode ? 'PŘIHLÁŠENÍ DO SOUNDMINE' : 'REGISTRACE',
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.music_note_rounded, size: 72, color: Colors.deepOrangeAccent),
              const SizedBox(height: 12),
              const Text(
                'SOUNDMINE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.0,
                ),
              ),
              const SizedBox(height: 32),

              // Políčko pro přezdívku - zobrazí se POUZE při registraci
              if (!_isLoginMode) ...[
                TextField(
                  controller: _usernameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Přezdívka (Username)',
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: const Color(0xFF181818),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'E-mail',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  filled: true,
                  fillColor: const Color(0xFF181818),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: true,
                onChanged: (val) => setState(() {}), // Aktualizuje stav kontroly při psaní
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Heslo',
                  labelStyle: TextStyle(color: Colors.grey[400]),
                  filled: true,
                  fillColor: const Color(0xFF181818),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Pole pro potvrzení hesla (zobrazí se POUZE při registraci)
              if (!_isLoginMode) ...[
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  onChanged: (val) => setState(() {}), // Aktualizuje stav kontroly při psaní
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Potvrzení hesla',
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    filled: true,
                    fillColor: const Color(0xFF181818),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: _confirmPasswordController.text.isNotEmpty
                        ? Icon(
                      _passwordsMatch ? Icons.check_circle : Icons.cancel,
                      color: _passwordsMatch ? Colors.green : Colors.redAccent,
                    )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                if (_confirmPasswordController.text.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _passwordsMatch ? '✓ Hesla se shodují' : '✗ Hesla se neshodují',
                      style: TextStyle(
                        color: _passwordsMatch ? Colors.green : Colors.redAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ] else ...[
                const SizedBox(height: 12),
              ],

              // Zaškrtávátko "Zapamatovat si mě" (zobrazí se při přihlášení)
              if (_isLoginMode) ...[
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      activeColor: Colors.deepOrangeAccent,
                      checkColor: Colors.white,
                      onChanged: (val) {
                        setState(() {
                          _rememberMe = val ?? true;
                        });
                      },
                    ),
                    const Text(
                      'Zapamatovat si mě',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrangeAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _authLoading ? null : _authenticate,
                  child: _authLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                    _isLoginMode ? 'PŘIHLÁSIT SE' : 'ZAREGISTROVAT SE',
                    style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLoginMode = !_isLoginMode;
                  });
                },
                child: Text(
                  _isLoginMode ? 'Nemáš účet? Zaregistruj se' : 'Už máš účet? Přihlas se',
                  style: const TextStyle(color: Colors.deepOrangeAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}