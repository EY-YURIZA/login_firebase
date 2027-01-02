import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:Pertemuan_11/api/api_service.dart';
import 'package:Pertemuan_11/models/voice_message.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// [SuaraLokal] Asisten suara AI: rekam WAV 16 kHz mono -> STT -> LLM stream -> TTS.
/// Mendukung input ketik juga agar mudah dites tanpa mikrofon.
class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<VoiceMessage> _messages = [];

  VoiceStage _stage = VoiceStage.idle;
  Timer? _autoStopTimer;
  StreamSubscription<void>? _playerCompleteSub;
  bool _stopSpeechRequested = false;

  bool get _busy =>
      _stage == VoiceStage.transcribing ||
      _stage == VoiceStage.thinking ||
      _stage == VoiceStage.speaking;

  @override
  void initState() {
    super.initState();
    _playerCompleteSub = _player.onPlayerComplete.listen((_) {
      if (mounted && _stage == VoiceStage.speaking) {
        setState(() => _stage = VoiceStage.idle);
      }
    });
  }

  @override
  void dispose() {
    _autoStopTimer?.cancel();
    _playerCompleteSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<VoiceTurn> _history() {
    final valid =
        _messages.where((m) => !m.failed && m.text.isNotEmpty).toList();
    final start = valid.length > 8 ? valid.length - 8 : 0;
    return [
      for (final m in valid.skip(start))
        VoiceTurn(role: m.role, content: m.text),
    ];
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _stopSpeaking() async {
    _stopSpeechRequested = true;
    await _player.stop();
    if (mounted && _stage == VoiceStage.speaking) {
      setState(() => _stage = VoiceStage.idle);
    }
  }

  Future<void> _toggleRecord() async {
    if (_stage == VoiceStage.recording) {
      await _stopRecording();
    } else if (_stage == VoiceStage.speaking) {
      await _stopSpeaking();
    } else if (_stage == VoiceStage.idle) {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        _showSnack('Izin mikrofon ditolak. Aktifkan di pengaturan HP.');
        return;
      }
      final dir = await getTemporaryDirectory();
      await _player.stop();
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: '${dir.path}/rekaman.wav',
      );
      if (!mounted) return;
      setState(() => _stage = VoiceStage.recording);

      // Hentikan otomatis di detik ke-55 agar tidak melewati batas 60 detik backend
      _autoStopTimer?.cancel();
      _autoStopTimer = Timer(const Duration(seconds: 55), () {
        if (_stage == VoiceStage.recording) _stopRecording();
      });
    } catch (e) {
      _showSnack('Gagal memulai rekaman: $e');
      if (mounted) setState(() => _stage = VoiceStage.idle);
    }
  }

  Future<void> _stopRecording() async {
    _autoStopTimer?.cancel();
    String? path;
    try {
      path = await _recorder.stop();
    } catch (e) {
      _showSnack('Gagal menghentikan rekaman: $e');
      if (mounted) setState(() => _stage = VoiceStage.idle);
      return;
    }

    if (path == null) {
      if (mounted) setState(() => _stage = VoiceStage.idle);
      return;
    }

    setState(() => _stage = VoiceStage.transcribing);
    try {
      final bytes = await File(path).readAsBytes();
      final text = await ApiService.transcribeVoice(bytes);
      if (!mounted) return;
      if (text.isEmpty) {
        _showSnack('Suara tidak terdeteksi.');
        setState(() => _stage = VoiceStage.idle);
        return;
      }
      await _askAssistant(text);
    } on ApiException catch (e) {
      _showSnack(e.message);
      if (mounted) setState(() => _stage = VoiceStage.idle);
    } catch (e) {
      _showSnack('Gagal memproses suara: $e');
      if (mounted) setState(() => _stage = VoiceStage.idle);
    }
  }

  Future<void> _sendTyped() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _stage != VoiceStage.idle) return;
    _textCtrl.clear();
    await _askAssistant(text);
  }

  Future<void> _askAssistant(String prompt) async {
    final history = _history();
    final userMsg = VoiceMessage(role: 'user', text: prompt);
    final reply = VoiceMessage(role: 'assistant');

    setState(() {
      _messages.add(userMsg);
      _messages.add(reply);
      _stage = VoiceStage.thinking;
    });
    _scrollToBottom();

    try {
      await for (final delta
          in ApiService.streamVoiceChat(prompt, history: history)) {
        if (!mounted) return;
        setState(() => reply.text += delta);
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        reply.failed = true;
        if (reply.text.isEmpty) reply.text = 'Gagal mendapat jawaban: $e';
      });
      _showSnack('$e');
      setState(() => _stage = VoiceStage.idle);
      return;
    }

    if (!mounted) return;
    if (reply.text.trim().isEmpty) {
      setState(() => _stage = VoiceStage.idle);
      return;
    }

    // Tahap TTS: jika gagal, teks jawaban tetap tampil
    _stopSpeechRequested = false;
    setState(() => _stage = VoiceStage.speaking);
    try {
      final wav = await ApiService.synthesizeVoice(reply.text);
      if (!mounted || _stopSpeechRequested) {
        if (mounted && _stage == VoiceStage.speaking) {
          setState(() => _stage = VoiceStage.idle);
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/balasan.wav');
      await file.writeAsBytes(wav, flush: true);
      await _player.play(DeviceFileSource(file.path));
    } catch (e) {
      _showSnack('Audio balasan gagal diputar: $e');
      if (mounted) setState(() => _stage = VoiceStage.idle);
    }
  }

  String _statusLabel() => switch (_stage) {
        VoiceStage.idle => 'Tekan mikrofon atau ketik pertanyaan',
        VoiceStage.recording => 'Merekam… tekan stop untuk mengirim',
        VoiceStage.transcribing => 'Mengubah suara ke teks…',
        VoiceStage.thinking => 'AI sedang menjawab…',
        VoiceStage.speaking => 'Membacakan jawaban… tekan stop untuk berhenti',
      };

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final canTapMic =
        _stage == VoiceStage.idle ||
        _stage == VoiceStage.recording ||
        _stage == VoiceStage.speaking;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SuaraLokal'),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'Hapus percakapan',
              onPressed: _busy ? null : () => setState(_messages.clear),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Mulai bicara atau ketik pertanyaan.\n'
                        'Riwayat 8 pesan terakhir ikut dikirim otomatis.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isUser = m.role == 'user';
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            color: m.failed
                                ? Colors.red.shade50
                                : (isUser ? primary : Colors.grey.shade200),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            m.text.isEmpty ? '…' : m.text,
                            style: TextStyle(
                              color: m.failed
                                  ? Colors.red.shade900
                                  : (isUser ? Colors.white : Colors.black87),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _statusLabel(),
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textCtrl,
                          enabled: _stage == VoiceStage.idle,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendTyped(),
                          decoration: const InputDecoration(
                            hintText: 'Atau ketik pertanyaan…',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _stage == VoiceStage.idle ? _sendTyped : null,
                        icon: const Icon(Icons.send),
                      ),
                      FloatingActionButton.small(
                        heroTag: 'voice_mic',
                        onPressed: canTapMic ? _toggleRecord : null,
                        backgroundColor: _stage == VoiceStage.recording
                            ? Colors.red.shade600
                            : (_stage == VoiceStage.speaking
                                ? Colors.orange.shade700
                                : primary),
                        child: Icon(
                          (_stage == VoiceStage.recording ||
                                  _stage == VoiceStage.speaking)
                              ? Icons.stop
                              : Icons.mic,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}