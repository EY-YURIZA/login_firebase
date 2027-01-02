/// [SuaraLokal] Status dan model percakapan asisten suara.
library;

enum VoiceStage { idle, recording, transcribing, thinking, speaking }

class VoiceTurn {
  final String role; // "user" | "assistant"
  final String content;

  const VoiceTurn({required this.role, required this.content});

  Map<String, String> toJson() => {'role': role, 'content': content};
}

class VoiceMessage {
  final String role;
  String text;
  bool failed;

  VoiceMessage({required this.role, this.text = '', this.failed = false});
}