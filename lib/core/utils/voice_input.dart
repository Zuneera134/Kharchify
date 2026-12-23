import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

/// Thin wrapper around [SpeechToText] so the UI can request a single spoken
/// phrase and get the transcript back (or null when nothing was heard).
class VoiceInput {
  final SpeechToText _stt = SpeechToText();
  bool _ready = false;

  bool get isReady => _ready;

  Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize();
    } catch (_) {
      _ready = false; // unsupported platform or permission denied
    }
    return _ready;
  }

  /// Listens until the speaker pauses or [timeout] passes and returns the
  /// transcript, or null when unavailable/empty.
  Future<String?> listen({Duration timeout = const Duration(seconds: 8)}) async {
    if (!await init()) return null;
    final completer = Completer<String?>();
    var heard = '';
    try {
      await _stt.listen(
        onResult: (result) {
          if (result.recognizedWords.trim().isNotEmpty) heard = result.recognizedWords.trim();
          if (result.finalResult && !completer.isCompleted) {
            completer.complete(heard.isEmpty ? null : heard);
          }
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
