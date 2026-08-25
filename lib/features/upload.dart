import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _artistController = TextEditingController();

  PlatformFile? _selectedFile;
  bool _isUploading = false;
  double _uploadProgress = 0.0;

  // Bezpečná funkce pro očištění diakritiky
  String _removeDiacritics(String str) {
    var withDiacritics = 'áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ';
    var withoutDiacritics = 'acdeeinorstuuyzACDEEINORSTUUYZ';

    for (int i = 0; i < withDiacritics.length; i++) {
      str = str.replaceAll(withDiacritics[i], withoutDiacritics[i]);
    }
    return str;
  }

  // Výběr audio souboru přes file_picker
  Future<void> _pickAudioFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        withData: kIsWeb, // Na webu potřebujeme bytes přímo v paměti
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFile = result.files.first;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chyba při výběru souboru'), backgroundColor: Colors.redAccent),
      );
    }
  }

  // Nahrání souboru do Supabase Storage a zápis do databáze
  Future<void> _uploadTrack() async {
    final title = _titleController.text.trim();
    final artist = _artistController.text.trim();

    if (title.isEmpty || artist.isEmpty || _selectedFile == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vyplň název, umělce a vyber audio soubor!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.1;
    });

    try {
      final fileExtension = _selectedFile!.extension ?? 'mp3';

      // Ošetření názvu – zbavíme se diakritiky a mezery nahradíme podtržítkem
      final cleanTitle = _removeDiacritics(title).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$cleanTitle.$fileExtension';
      final filePath = 'tracks/$fileName';

      setState(() => _uploadProgress = 0.3);

      // 1. Nahrání souboru do Supabase Storage bucketu 'audio-bucket'
      if (kIsWeb) {
        if (_selectedFile!.bytes != null) {
          await supabase.storage.from('audio-bucket').uploadBinary(
            filePath,
            _selectedFile!.bytes!,
            fileOptions: FileOptions(upsert: true, contentType: 'audio/$fileExtension'),
          );
        } else {
          throw Exception('Soubor nemá žádná data (bytes).');
        }
      } else {
        if (_selectedFile!.path != null) {
          await supabase.storage.from('audio-bucket').upload(
            filePath,
            File(_selectedFile!.path!),
            fileOptions: const FileOptions(upsert: true),
          );
        } else {
          throw Exception('Cesta k souboru není dostupná.');
        }
      }

      setState(() => _uploadProgress = 0.7);

      // 2. Získání veřejné URL adresy nahraného souboru
      final audioUrl = supabase.storage.from('audio-bucket').getPublicUrl(filePath);

      // 3. Uložení záznamu do tabulky 'tracks' v Supabase databázi
      await supabase.from('tracks').insert({
        'title': title,
        'artist': artist,
        'audio_url': audioUrl,
        'created_at': DateTime.now().toIso8601String(),
      });

      setState(() {
        _uploadProgress = 1.0;
        _isUploading = false;
      });

      // Úspěch -> vyčištění formuláře
      _titleController.clear();
      _artistController.clear();
      setState(() {
        _selectedFile = null;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Track byl úspěšně nahrán!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() {
        _isUploading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chyba při nahrávání: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text(
          'NAHRÁT TRACK',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2.0),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Název tracku
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Název tracku',
                labelStyle: TextStyle(color: Colors.grey[500]),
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
            const SizedBox(height: 16),

            // Umělec
            TextField(
              controller: _artistController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Umělec / Autor',
                labelStyle: TextStyle(color: Colors.grey[500]),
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
            const SizedBox(height: 24),

            // Výběr souboru box
            GestureDetector(
              onTap: _isUploading ? null : _pickAudioFile,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFF181818),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _selectedFile != null
                        ? Colors.deepOrangeAccent
                        : Colors.white.withValues(alpha: 0.1),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _selectedFile != null ? Icons.audiotrack_rounded : Icons.cloud_upload_rounded,
                      size: 48,
                      color: Colors.deepOrangeAccent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedFile != null
                          ? _selectedFile!.name
                          : 'Klepni pro výběr audio souboru (MP3, WAV)',
                      style: TextStyle(
                        color: _selectedFile != null ? Colors.white : Colors.grey[400],
                        fontWeight: _selectedFile != null ? FontWeight.bold : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Indikátor nahrávání / Tlačítko
            if (_isUploading) ...[
              LinearProgressIndicator(
                value: _uploadProgress,
                color: Colors.deepOrangeAccent,
                backgroundColor: const Color(0xFF252525),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Nahrávám track do Supabase...',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ] else ...[
              ElevatedButton(
                onPressed: _uploadTrack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrangeAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'NAHRÁT NA SOUNDMINE',
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}