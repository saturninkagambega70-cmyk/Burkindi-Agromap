import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../constants/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api_service.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _loading = false;
  final _picker = ImagePicker();
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _speechReady = false;

  final List<String> _suggestions = [
    'Quelles cultures conviennent au Burkina Faso ?',
    'Comment traiter les maladies du maïs ?',
    'Quand semer le sorgho ?',
    'Conseils pour l\'irrigation en saison sèche',
  ];

  Future<void> _send({String? text}) async {
    final msg = (text ?? _controller.text).trim();
    if (msg.isEmpty) return;
    setState(() {
      _messages.add({'role': 'user', 'content': msg});
      _loading = true;
      _controller.clear();
    });
    try {
      final res = await ApiService().aiChat(
        _messages.map((m) => {'role': m['role'] as String, 'content': m['content'] as String}).toList(),
      );
      setState(() => _messages.add({'role': 'assistant', 'content': res['reply']?.toString() ?? 'Pas de réponse.'}));
    } catch (e) {
      setState(() => _messages.add({'role': 'assistant', 'content': 'Erreur: $e'}));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 70);
    if (file == null) return;
    setState(() {
      _messages.add({'role': 'user', 'content': '📷 Image envoyée pour analyse', 'image': file.path});
      _loading = true;
    });
    try {
      final bytes = await File(file.path).readAsBytes();
      final b64 = base64Encode(bytes);
      final res = await ApiService().aiAnalyzeImage(b64);
      final diag = res['diagnosis']?.toString() ?? '';
      final recs = (res['recommendations'] as List?)?.join('\n• ') ?? '';
      setState(() => _messages.add({
            'role': 'assistant',
            'content': '📷 Analyse image:\n$diag\n\nRecommandations:\n• $recs',
          }));
    } catch (e) {
      setState(() => _messages.add({'role': 'assistant', 'content': 'Erreur image: $e'}));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showImageSource() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galerie'),
              onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.gallery); },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Caméra'),
              onTap: () { Navigator.pop(ctx); _pickImage(ImageSource.camera); },
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _toggleListening() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    try {
      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == SpeechToText.doneStatus ||
                status == SpeechToText.notListeningStatus) {
              setState(() => _isListening = false);
            }
          },
          onError: (error) {
            if (!mounted) return;
            setState(() => _isListening = false);
            _showSnack(l10n.microphonePermission, AppColors.error);
          },
        );
      }
      if (!_speechReady) {
        _showSnack(l10n.voiceUnavailable, AppColors.error);
        return;
      }

      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _controller.text = result.recognizedWords;
            _controller.selection = TextSelection.fromPosition(
              TextPosition(offset: _controller.text.length),
            );
          });
          if (result.finalResult) {
            setState(() => _isListening = false);
          }
        },
        localeId: 'fr_FR',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isListening = false);
      _showSnack(l10n.voiceUnavailable, AppColors.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agro IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Effacer',
            onPressed: () => setState(() => _messages.clear()),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_messages.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _suggestions.map((s) => ActionChip(
                      label: Text(s),
                      onPressed: () => _send(text: s),
                    )).toList(),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isUser = m['role'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(10),
                    constraints: const BoxConstraints(maxWidth: 340),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.green[100] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (m['image'] != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(m['image'] as String), height: 140, fit: BoxFit.cover),
                            ),
                          ),
                        SelectableText(m['content']?.toString() ?? ''),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_loading) const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()),
          if (_isListening)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mic, color: AppColors.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.listening,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: _toggleListening,
                    child: Text(AppLocalizations.of(context)!.stopListening),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(onPressed: _showImageSource, icon: const Icon(Icons.add_a_photo)),
                IconButton(
                  onPressed: _toggleListening,
                  tooltip: AppLocalizations.of(context)!.voiceInput,
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: _isListening ? AppColors.error : null,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(hintText: 'Posez votre question à Agro IA...'),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                IconButton(onPressed: () => _send(), icon: const Icon(Icons.send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
