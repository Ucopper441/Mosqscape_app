import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AiTtsService {
  final speakingNotifier = ValueNotifier(false);
  bool get isSpeaking => speakingNotifier.value;
  FlutterTts? _engine;
  bool _disposed = false;
  int _request = 0;

  Future<void> speakGreeting() =>
      speak('Which mosque would you like to visit?');

  Future<void> speak(String text) async {
    if (_disposed || text.isEmpty) return;
    final request = ++_request;
    try {
      final engine = _engine ??= FlutterTts();
      await engine.stop();
      await engine.awaitSpeakCompletion(true);
      if (request != _request) return;
      speakingNotifier.value = true;
      await engine.speak(text);
    } catch (_) {
      // Speech is optional on platforms without a TTS engine.
      debugPrint('Speech playback unavailable');
    } finally {
      if (request == _request) speakingNotifier.value = false;
    }
  }

  Future<void> stop() async {
    ++_request;
    if (!_disposed) speakingNotifier.value = false;
    try {
      await _engine?.stop();
    } catch (_) {
      debugPrint('Speech playback unavailable');
    }
  }

  void dispose() {
    _disposed = true;
    stop();
    speakingNotifier.dispose();
  }
}
