import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef VoiceSpeakDelegate = Future<bool> Function({
  required String text,
  required String languageCode,
  required double speechRate,
});

typedef VoiceStopDelegate = Future<void> Function();

/// Cross-platform Text-to-Speech controller backed by native Android
/// `TextToSpeech` and iOS `AVSpeechSynthesizer` over `com.faysoft.visualcheckup/tts`.
class VoiceReadAloudService extends ChangeNotifier {
  VoiceReadAloudService({
    VoiceSpeakDelegate? speakOverride,
    VoiceStopDelegate? stopOverride,
    bool bindPlatformChannel = true,
  })  : _speakOverride = speakOverride,
        _stopOverride = stopOverride {
    if (bindPlatformChannel && speakOverride == null) {
      try {
        _channel.setMethodCallHandler(_handleNativeCallback);
      } catch (_) {}
    }
  }

  static final VoiceReadAloudService instance = VoiceReadAloudService();

  static const MethodChannel _channel =
      MethodChannel('com.faysoft.visualcheckup/tts');

  final VoiceSpeakDelegate? _speakOverride;
  final VoiceStopDelegate? _stopOverride;

  String? _activeSessionId;
  bool _busy = false;

  String? get activeSessionId => _activeSessionId;
  bool get isSpeaking => _activeSessionId != null;
  bool get isBusy => _busy;

  bool isSpeakingId(String sessionId) => _activeSessionId == sessionId;

  Future<dynamic> _handleNativeCallback(MethodCall call) async {
    if (call.method == 'onSpeechComplete' || call.method == 'onSpeechError') {
      if (_activeSessionId != null) {
        _activeSessionId = null;
        notifyListeners();
      }
    }
  }

  @visibleForTesting
  void simulateSpeechCompleteForTest() {
    if (_activeSessionId != null) {
      _activeSessionId = null;
      notifyListeners();
    }
  }

  /// Cleans markdown markers, bullets, and extra line breaks into smooth,
  /// natural spoken sentences.
  static String sanitizeForSpeech(String raw) {
    var text = raw
        .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
        .replaceAllMapped(RegExp(r'`([^`]*)`'), (m) => m.group(1) ?? '')
        .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('~~', '')
        .replaceAll('•', '. ')
        .replaceAll('·', ', ')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '. ')
        .replaceAll(RegExp(r'\r?\n+'), '. ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    text = text.replaceAllMapped(
      RegExp(r'([.!?])\s*[.!?]+'),
      (m) => m.group(1) ?? '.',
    );
    if (text.startsWith('.')) {
      text = text.replaceFirst(RegExp(r'^\.+\s*'), '');
    }
    return text.trim();
  }

  Future<bool> toggleSpeak({
    required String sessionId,
    required String text,
    required String languageCode,
    double speechRate = 0.95,
  }) async {
    if (_activeSessionId == sessionId) {
      await stop(onlySessionId: sessionId);
      return true;
    }

    final clean = sanitizeForSpeech(text);
    if (clean.isEmpty) return false;

    if (_activeSessionId != null) {
      await stop();
    }

    _busy = true;
    _activeSessionId = sessionId;
    notifyListeners();

    bool started = false;
    try {
      if (_speakOverride != null) {
        started = await _speakOverride(
          text: clean,
          languageCode: languageCode,
          speechRate: speechRate,
        );
      } else if (!kIsWeb) {
        final ok = await _channel.invokeMethod<bool>('speak', <String, dynamic>{
          'text': clean,
          'languageCode': languageCode,
          'speechRate': speechRate,
        });
        started = ok ?? false;
      }
    } catch (_) {
      started = false;
    } finally {
      _busy = false;
      if (!started && _activeSessionId == sessionId) {
        _activeSessionId = null;
      }
      notifyListeners();
    }
    return started;
  }

  Future<void> stop({String? onlySessionId}) async {
    if (onlySessionId != null && _activeSessionId != onlySessionId) {
      return;
    }
    if (_activeSessionId == null && _stopOverride == null) {
      return;
    }
    _activeSessionId = null;
    notifyListeners();
    try {
      if (_stopOverride != null) {
        await _stopOverride();
      } else if (!kIsWeb) {
        await _channel.invokeMethod<bool>('stop');
      }
    } catch (_) {}
  }
}
