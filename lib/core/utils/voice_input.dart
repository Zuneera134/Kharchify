import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

// One-shot speech-to-text: listen for a phrase and return the transcript.
class VoiceInput {
  final SpeechToText _stt = SpeechToText();
  bool _ready = false;

  Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize();
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  Future<String?> listen({Duration timeout = const Duration(seconds: 8)}) async {
    if (!await init()) return null;
    final completer = Completer<String?>();
    var heard = '';
    try {
      await _stt.listen(
        onResult: (result) {
          if (result.recognizedWords.trim().isNotEmpty) heard = result.recognizedWords.trim();
          if (result.finalResult && !completer.isCompleted) completer.complete(heard.isEmpty ? null : heard);
        },
        listenOptions: SpeechListenOptions(
          cancelOnError: true,
          partialResults: true,
          listenFor: timeout,
          pauseFor: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete(null);
      return null;
    }
    try {
      return await completer.future.timeout(timeout + const Duration(seconds: 3));
    } on TimeoutException {
      await _stt.stop();
      return heard.isEmpty ? null : heard;
    }
  }

  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
