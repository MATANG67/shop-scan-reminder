import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class MatchResult {
  final double score;
  final bool isMatch;

  const MatchResult({
    required this.score,
    required this.isMatch,
  });

  int get percentage => (score * 100).round().clamp(0, 100);
}

class ImageMatcher {
  static const double defaultThreshold = 0.72;

  static Future<MatchResult> compareFiles(
    String referencePath,
    Uint8List candidateBytes, {
    double threshold = defaultThreshold,
  }) async {
    if (referencePath.isEmpty || candidateBytes.isEmpty) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
    try {
      final file = File(referencePath);
      if (!await file.exists()) {
        return const MatchResult(score: 0.0, isMatch: false);
      }
      final refBytes = await file.readAsBytes();
      return await compareBytes(refBytes, candidateBytes, threshold: threshold);
    } catch (_) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
  }

  static Future<MatchResult> compareBytes(
    Uint8List referenceBytes,
    Uint8List candidateBytes, {
    double threshold = defaultThreshold,
  }) async {
    if (referenceBytes.isEmpty || candidateBytes.isEmpty) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
    try {
      final refImg = img.decodeImage(referenceBytes);
      final candImg = img.decodeImage(candidateBytes);
      if (refImg == null || candImg == null) {
        return const MatchResult(score: 0.0, isMatch: false);
      }

      final dHashSim = _dHashSimilarity(refImg, candImg);
      final histSim = _rgbHistogramCosine(refImg, candImg);
      final combined = (0.45 * dHashSim + 0.55 * histSim).clamp(0.0, 1.0);
      return MatchResult(score: combined, isMatch: combined >= threshold);
    } catch (_) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
  }

  static double _dHashSimilarity(img.Image a, img.Image b) {
    final hashA = _computeDHash(a);
    final hashB = _computeDHash(b);
    int same = 0;
    for (int i = 0; i < 64; i++) {
      if (hashA[i] == hashB[i]) same++;
    }
    return same / 64.0;
  }

  static List<bool> _computeDHash(img.Image source) {
    final small = img.copyResize(source, width: 9, height: 8);
    final gray = img.grayscale(small);
    final bits = List<bool>.filled(64, false);
    int idx = 0;
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 8; x++) {
        final left = gray.getPixel(x, y).r;
        final right = gray.getPixel(x + 1, y).r;
        bits[idx++] = left > right;
      }
    }
    return bits;
  }

  static double _rgbHistogramCosine(img.Image a, img.Image b) {
    final histA = _computeRgbHistogram(a);
    final histB = _computeRgbHistogram(b);
    double dot = 0;
    double normA = 0;
    double normB = 0;
    for (int i = 0; i < histA.length; i++) {
      dot += histA[i] * histB[i];
      normA += histA[i] * histA[i];
      normB += histB[i] * histB[i];
    }
    if (normA == 0 || normB == 0) return 0.0;
    return (dot / (math.sqrt(normA) * math.sqrt(normB))).clamp(0.0, 1.0);
  }

  static List<double> _computeRgbHistogram(img.Image source) {
    final resized = img.copyResize(source, width: 48, height: 48);
    final bins = List<double>.filled(48, 0.0);
    for (int y = 0; y < resized.height; y++) {
      for (int x = 0; x < resized.width; x++) {
        final p = resized.getPixel(x, y);
        final rBin = (p.r.toInt() * 16 ~/ 256).clamp(0, 15);
        final gBin = (p.g.toInt() * 16 ~/ 256).clamp(0, 15);
        final bBin = (p.b.toInt() * 16 ~/ 256).clamp(0, 15);
        bins[rBin] += 1.0;
        bins[16 + gBin] += 1.0;
        bins[32 + bBin] += 1.0;
      }
    }
    return bins;
  }
}
