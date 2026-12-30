import 'package:flutter_tts/flutter_tts.dart';

class SoundboxService {
  SoundboxService._();
  static final SoundboxService instance = SoundboxService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> speakPayment({
    required double amount,
    required String method,
  }) async {
    try {
      if (!_initialized) {
        await _tts.setLanguage('en-IN');
        await _tts.setSpeechRate(0.5);
        await _tts.setVolume(1.0);
        _initialized = true;
      }
      final rupees = amount == amount.roundToDouble()
          ? amount.toInt().toString()
          : amount.toStringAsFixed(2);
      await _tts.speak('Received $rupees rupees via $method');
    } catch (_) {}
  }
}
