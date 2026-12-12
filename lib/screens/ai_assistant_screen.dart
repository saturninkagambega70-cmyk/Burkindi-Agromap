import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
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
  final FlutterTts _tts = FlutterTts();
  bool _isListening = false;
  bool _speechReady = false;
  bool _autoSpeak = true;
  bool _isSpeaking = false;

  final List<String> _suggestions = [
    'Quand semer le maïs au Burkina Faso ?',
    'Comment traiter la chenille légionnaire ?',
    'Conseils irrigation en saison sèche',
    'Comment améliorer un sol pauvre ?',
    'Quel engrais pour la tomate ?',
    'Comment conserver la récolte ?',
  ];

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage('fr-FR');
    await _tts.setSpeechRate(0.47);
    await _tts.setPitch(1.0);
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        // Préfère une voix française "réseau/haute qualité" si disponible (Google TTS)
        Map? best;
        for (final v in voices) {
          if (v is! Map) continue;
          final locale = (v['locale'] ?? '').toString().toLowerCase();
          final name = (v['name'] ?? '').toString().toLowerCase();
          if (!locale.startsWith('fr')) continue;
          best ??= v;
          final isNetwork = name.contains('network') || name.contains('neural') || name.contains('wavenet') || name.contains('enhanced');
          final isFemale = name.contains('female') || name.contains('fr-fr-x');
          if (isNetwork || isFemale) {
            best = v;
            if (isNetwork) break;
          }
        }
        if (best != null) {
          await _tts.setVoice({
            'name': best['name'].toString(),
            'locale': best['locale'].toString(),
          });
        }
      }
    } catch (_) {
      // garde la voix par défaut
    }
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  String _ttsClean(String text) {
    var s = text;
    // enlever markdown / symboles qui gênent la lecture
    s = s.replaceAll(RegExp(r'```[\\s\\S]*?```'), ' ');
    s = s.replaceAll(RegExp(r'`([^`]*)`'), r'$1');
    s = s.replaceAll(RegExp(r'\\*\\*([^*]+)\\*\\*'), r'$1');
    s = s.replaceAll(RegExp(r'__([^_]+)__'), r'$1');
    s = s.replaceAll(RegExp(r'[*_#>]+'), ' ');
    s = s.replaceAll(RegExp(r'\\[(.*?)\\]\\((.*?)\\)'), r'$1');
    s = s.replaceAll(RegExp(r'https?://\\S+'), ' ');
    // puces/listes -> pause naturelle
    s = s.replaceAll(RegExp(r'^\\s*[-•▪◦]\\s*', multiLine: true), '. ');
    s = s.replaceAll(RegExp(r'^\\s*\\d+[.)]\\s*', multiLine: true), '. ');
    // emojis / caractères spéciaux fréquents
    s = s.replaceAll(RegExp(r'[📷🌿✅❌⚠️👉🔊🟢🔴⭐️💡]'), ' ');
    s = s.replaceAll('&', ' et ');
    s = s.replaceAll(RegExp(r'\\$+'), ' ');
    s = s.replaceAll('%', ' pour cent ');
    s = s.replaceAll('/', ' sur ');
    s = s.replaceAll(':', ',');
    s = s.replaceAll(RegExp(r'\\s+'), ' ').trim();
    return s;
  }

  Future<void> _speak(String text) async {
    final clean = _ttsClean(text);
    if (clean.isEmpty) return;
    await _tts.stop();
    await _tts.speak(clean);
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _isSpeaking = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  Future<void> _send({String? text}) async {
    final msg = (text ?? _controller.text).trim();
    if (msg.isEmpty || _loading) return;
    setState(() {
      _messages.add({'role': 'user', 'content': msg});
      _loading = true;
      _controller.clear();
    });
    String replyText = '';
    try {
      final res = await ApiService().aiChat(
        _messages
            .map((m) => {
                  'role': m['role'] as String,
                  'content': m['content'] as String,
                })
            .toList(),
      );
      replyText = res['reply']?.toString() ?? 'Pas de réponse.';
      setState(() => _messages.add({'role': 'assistant', 'content': replyText}));
    } catch (e) {
      replyText = 'Erreur: $e';
      setState(() => _messages.add({'role': 'assistant', 'content': replyText}));
    } finally {
      setState(() => _loading = false);
    }
    if (_autoSpeak && replyText.isNotEmpty && !replyText.startsWith('Erreur')) {
      await _speak(replyText);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 70);
    if (file == null) return;
    setState(() {
      _messages.add({
        'role': 'user',
        'content': '📷 Image envoyée pour analyse',
        'image': file.path,
      });
      _loading = true;
    });
    String replyText = '';
    try {
      final bytes = await File(file.path).readAsBytes();
      final b64 = base64Encode(bytes);
      final res = await ApiService().aiAnalyzeImage(b64);
      final diag = res['diagnosis']?.toString() ?? '';
      final recs = (res['recommendations'] as List?)?.join('\n• ') ?? '';
      replyText = '📷 Analyse image:\n$diag\n\nRecommandations:\n• $recs';
      setState(() => _messages.add({'role': 'assistant', 'content': replyText}));
    } catch (e) {
      replyText = 'Erreur image: $e';
      setState(() => _messages.add({'role': 'assistant', 'content': replyText}));
    } finally {
      setState(() => _loading = false);
    }
    if (_autoSpeak && replyText.isNotEmpty && !replyText.startsWith('Erreur')) {
      await _speak(replyText);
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
            final text = result.recognizedWords.trim();
            if (text.isNotEmpty) {
              _send(text: text);
            }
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
            icon: Icon(_autoSpeak ? Icons.volume_up : Icons.volume_off),
            tooltip: _autoSpeak
                ? 'Désactiver la lecture vocale'
                : 'Activer la lecture vocale',
            onPressed: () async {
              final next = !_autoSpeak;
              setState(() => _autoSpeak = next);
              if (!next) await _stopSpeaking();
            },
          ),
          if (_isSpeaking)
            IconButton(
              icon: const Icon(Icons.stop_circle_outlined),
              tooltip: 'Arrêter la lecture',
              onPressed: _stopSpeaking,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Effacer',
            onPressed: () async {
              await _stopSpeaking();
              setState(() => _messages.clear());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🌿 Agro IA — votre assistant agricole',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Posez une question (culture, irrigation, maladie, engrais…) '
                          'ou envoyez une photo de plante. Conseils adaptés au Burkina Faso.',
                          style: TextStyle(color: AppColors.grayDark),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _suggestions
                              .map(
                                (s) => ActionChip(
                                  label: Text(s),
                                  onPressed: () => _send(text: s),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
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
                              if (!isUser)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: IconButton(
                                    icon: const Icon(Icons.volume_up, size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Lire la réponse',
                                    onPressed: () =>
                                        _speak(m['content']?.toString() ?? ''),
                                  ),
                                ),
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
