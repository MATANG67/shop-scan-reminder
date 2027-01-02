import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class NanoBananaResult {
  final File imageFile;
  final String mimeType;

  const NanoBananaResult({
    required this.imageFile,
    required this.mimeType,
  });
}

class NanoBananaService {
  NanoBananaService._();
  static final NanoBananaService instance = NanoBananaService._();

  // Injected privately at build time via --dart-define=GEMINI_API_KEY=...
  // Never hardcoded in source code and never displayed anywhere in the UI.
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-nano-banana-2.1';
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/interactions';

  bool get isConfigured => _apiKey.trim().isNotEmpty;

  Future<NanoBananaResult> generateImage(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      throw Exception('Please enter a prompt or pick a readymade template.');
    }
    if (!isConfigured) {
      throw Exception(
        'AI Image Generator (Beta) is not configured in this build yet.',
      );
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.postUrl(Uri.parse(_endpoint));
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('x-goog-api-key', _apiKey);

      final payload = jsonEncode({
        'model': _model,
        'input': trimmed,
        'response_modalities': ['image'],
        'response_format': {
          'type': 'image',
          'aspect_ratio': '1:1',
        },
      });
      request.add(utf8.encode(payload));

      final response =
          await request.close().timeout(const Duration(seconds: 60));
      final bodyText = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Image generation failed (HTTP ${response.statusCode}). Please try again.',
        );
      }

      final decoded = jsonDecode(bodyText);
      String? b64Data;
      String mimeType = 'image/png';

      if (decoded is Map<String, dynamic>) {
        // Interactions API: check outputs or steps -> model_output -> content
        final outputs = decoded['outputs'];
        if (outputs is List) {
          for (final item in outputs) {
            if (item is Map<String, dynamic> &&
                item['type'] == 'image' &&
                item['data'] is String) {
              b64Data = item['data'] as String;
              mimeType = (item['mime_type'] as String?) ?? mimeType;
            }
          }
        }
        if (b64Data == null) {
          final steps = decoded['steps'];
          if (steps is List) {
            for (final step in steps) {
              if (step is Map<String, dynamic> &&
                  step['type'] == 'model_output') {
                final content = step['content'];
                if (content is List) {
                  for (final part in content) {
                    if (part is Map<String, dynamic> &&
                        part['type'] == 'image' &&
                        part['data'] is String) {
                      b64Data = part['data'] as String;
                      mimeType = (part['mime_type'] as String?) ?? mimeType;
                    }
                  }
                }
              }
            }
          }
        }
      }

      if (b64Data == null || b64Data.isEmpty) {
        throw Exception('No image returned by Nano Banana API.');
      }

      final bytes = base64Decode(b64Data);
      final dir = await getTemporaryDirectory();
      final ext = mimeType.contains('jpeg') || mimeType.contains('jpg')
          ? 'jpg'
          : 'png';
      final outFile = File('${dir.path}/moneyzment_ai_${const Uuid().v4()}.$ext');
      await outFile.writeAsBytes(bytes, flush: true);

      return NanoBananaResult(imageFile: outFile, mimeType: mimeType);
    } finally {
      client.close(force: true);
    }
  }
}
