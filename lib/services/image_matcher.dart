import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class MatchResult {
  final double score;
  final bool isMatch;
  final bool isManual;

  const MatchResult({
    required this.score,
    required this.isMatch,
    this.isManual = false,
  });

  int get percentage => (score * 100).round().clamp(0, 100);
}

class ImageMatcher {
  static const double defaultThreshold = 0.74;
  static const int minManualConfirmPercentage = 35;

  static bool canManualConfirm(MatchResult result) =>
      result.isMatch || result.percentage >= minManualConfirmPercentage;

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
      final spatialHistSim = _spatialRgbHistogramCosine(refImg, candImg);
      final nccSim = _grayscaleNcc(refImg, candImg);
      final combined =
          (0.35 * dHashSim + 0.35 * spatialHistSim + 0.30 * nccSim)
              .clamp(0.0, 1.0);
      return MatchResult(score: combined, isMatch: combined >= threshold);
    } catch (_) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
  }

  static double _dHashSimilarity(img.Image a, img.Image b) {
    final hashA = _computeDHash(a);
    final hashB = _computeDHash(b);
    int same = 0;
    for (int i = 0; i < hashA.length; i++) {
      if (hashA[i] == hashB[i]) same++;
    }
    return same / hashA.length;
  }

  static List<bool> _computeDHash(img.Image source) {
    final small = img.copyResize(source, width: 17, height: 16);
    final gray = img.grayscale(small);
    final bits = List<bool>.filled(256, false);
    int idx = 0;
    for (int y = 0; y < 16; y++) {
      for (int x = 0; x < 16; x++) {
        final left = gray.getPixel(x, y).r;
        final right = gray.getPixel(x + 1, y).r;
        bits[idx++] = left > right;
      }
    }
    return bits;
  }

  static double _grayscaleNcc(img.Image a, img.Image b) {
    final ga = img.grayscale(img.copyResize(a, width: 16, height: 16));
    final gb = img.grayscale(img.copyResize(b, width: 16, height: 16));
    final valsA = List<double>.filled(256, 0.0);
    final valsB = List<double>.filled(256, 0.0);
    double sumA = 0;
    double sumB = 0;
    int idx = 0;
    for (int y = 0; y < 16; y++) {
      for (int x = 0; x < 16; x++) {
        final va = ga.getPixel(x, y).r.toDouble();
        final vb = gb.getPixel(x, y).r.toDouble();
        valsA[idx] = va;
        valsB[idx] = vb;
        sumA += va;
        sumB += vb;
        idx++;
      }
    }
    final meanA = sumA / 256.0;
    final meanB = sumB / 256.0;
    double num = 0;
    double denA = 0;
    double denB = 0;
    for (int i = 0; i < 256; i++) {
      final da = valsA[i] - meanA;
      final db = valsB[i] - meanB;
      num += da * db;
      denA += da * da;
      denB += db * db;
    }
    if (denA < 1e-6 && denB < 1e-6) return 1.0;
    if (denA < 1e-6 || denB < 1e-6) return 0.0;
    return (num / (math.sqrt(denA) * math.sqrt(denB))).clamp(0.0, 1.0);
  }

  static double _spatialRgbHistogramCosine(img.Image a, img.Image b) {
    final histA = _computeSpatialRgbHistogram(a);
    final histB = _computeSpatialRgbHistogram(b);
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

  static List<double> _computeSpatialRgbHistogram(img.Image source) {
    final resized = img.copyResize(source, width: 48, height: 48);
    // 3x3 spatial cells x 24 RGB bins = 216 features
    final bins = List<double>.filled(9 * 24, 0.0);
    for (int y = 0; y < 48; y++) {
      final cellY = (y * 3 ~/ 48).clamp(0, 2);
      for (int x = 0; x < 48; x++) {
        final cellX = (x * 3 ~/ 48).clamp(0, 2);
        final offset = (cellY * 3 + cellX) * 24;
        final p = resized.getPixel(x, y);
        final rBin = (p.r.toInt() * 8 ~/ 256).clamp(0, 7);
        final gBin = (p.g.toInt() * 8 ~/ 256).clamp(0, 7);
        final bBin = (p.b.toInt() * 8 ~/ 256).clamp(0, 7);
        bins[offset + rBin] += 1.0;
        bins[offset + 8 + gBin] += 1.0;
        bins[offset + 16 + bBin] += 1.0;
      }
    }
    return bins;
  }
}
