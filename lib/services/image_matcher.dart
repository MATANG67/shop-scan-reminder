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
  static const double defaultThreshold = 0.68;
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
      final rawRef = img.decodeImage(referenceBytes);
      final rawCand = img.decodeImage(candidateBytes);
      if (rawRef == null || rawCand == null) {
        return const MatchResult(score: 0.0, isMatch: false);
      }

      // Normalize EXIF orientation and center-crop to square
      final ref = _prepareSquare(img.bakeOrientation(rawRef), cropFactor: 0.90);
      final candMain =
          _prepareSquare(img.bakeOrientation(rawCand), cropFactor: 0.90);
      final candZoom =
          _prepareSquare(img.bakeOrientation(rawCand), cropFactor: 0.76);

      final hsvMain = _hsvSimilarity(ref, candMain);
      final hsvZoom = _hsvSimilarity(ref, candZoom);
      final bestHsv = math.max(hsvMain, hsvZoom);

      final structMain = _bestShiftStructure(ref, candMain);
      final structZoom = _bestShiftStructure(ref, candZoom);
      final bestGray = math.max(structMain.gray, structZoom.gray);
      final bestEdge = math.max(structMain.edge, structZoom.edge);

      // Calibrate out random baseline noise so unrelated images score low (< 25%)
      // while aligned/slightly-shifted same products score high (75% - 100%).
      final calGray = ((bestGray - 0.15) / 0.85).clamp(0.0, 1.0);
      final calEdge = ((bestEdge - 0.15) / 0.85).clamp(0.0, 1.0);
      final calHsv = ((bestHsv - 0.30) / 0.70).clamp(0.0, 1.0);

      double combined =
          (0.38 * calGray + 0.34 * calEdge + 0.28 * calHsv).clamp(0.0, 1.0);

      // Gate: if both structure components disagree OR color disagrees strongly,
      // penalize so different products don't hover around 40-50%.
      if ((calGray < 0.25 && calEdge < 0.25) || calHsv < 0.25) {
        combined = (combined * 0.45).clamp(0.0, 1.0);
      }

      return MatchResult(score: combined, isMatch: combined >= threshold);
    } catch (_) {
      return const MatchResult(score: 0.0, isMatch: false);
    }
  }

  static img.Image _prepareSquare(img.Image src, {double cropFactor = 0.90}) {
    final side = (math.min(src.width, src.height) * cropFactor)
        .round()
        .clamp(1, math.min(src.width, src.height));
    final x = ((src.width - side) / 2).round();
    final y = ((src.height - side) / 2).round();
    return img.copyCrop(src, x: x, y: y, width: side, height: side);
  }

  static ({double gray, double edge}) _bestShiftStructure(
    img.Image ref,
    img.Image cand,
  ) {
    const int size = 32;
    final refGray = _extractGrayMatrix(ref, size);
    final candGray = _extractGrayMatrix(cand, size);
    final refEdge = _extractEdgeMatrix(refGray, size);
    final candEdge = _extractEdgeMatrix(candGray, size);

    double bestGray = 0.0;
    double bestEdge = 0.0;
    const shifts = [-4, -2, 0, 2, 4];

    for (final dy in shifts) {
      for (final dx in shifts) {
        final g = _shiftedNcc(refGray, candGray, size, dx, dy);
        final e = _shiftedNcc(refEdge, candEdge, size, dx, dy);
        if (g > bestGray) bestGray = g;
        if (e > bestEdge) bestEdge = e;
      }
    }
    return (gray: bestGray, edge: bestEdge);
  }

  static List<double> _extractGrayMatrix(img.Image source, int size) {
    final small = img.grayscale(img.copyResize(source, width: size, height: size));
    final out = List<double>.filled(size * size, 0.0);
    int idx = 0;
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        out[idx++] = small.getPixel(x, y).r.toDouble();
      }
    }
    return out;
  }

  static List<double> _extractEdgeMatrix(List<double> gray, int size) {
    final out = List<double>.filled(size * size, 0.0);
    for (int y = 1; y < size - 1; y++) {
      for (int x = 1; x < size - 1; x++) {
        final gx = gray[y * size + (x + 1)] - gray[y * size + (x - 1)];
        final gy = gray[(y + 1) * size + x] - gray[(y - 1) * size + x];
        out[y * size + x] = math.sqrt(gx * gx + gy * gy);
      }
    }
    return out;
  }

  static double _shiftedNcc(
    List<double> a,
    List<double> b,
    int size,
    int dx,
    int dy,
  ) {
    final xStart = math.max(0, -dx);
    final xEnd = math.min(size, size - dx);
    final yStart = math.max(0, -dy);
    final yEnd = math.min(size, size - dy);
    final count = (xEnd - xStart) * (yEnd - yStart);
    if (count < 16) return 0.0;

    double sumA = 0.0;
    double sumB = 0.0;
    for (int y = yStart; y < yEnd; y++) {
      final rowA = y * size;
      final rowB = (y + dy) * size + dx;
      for (int x = xStart; x < xEnd; x++) {
        sumA += a[rowA + x];
        sumB += b[rowB + x];
      }
    }
    final meanA = sumA / count;
    final meanB = sumB / count;

    double num = 0.0;
    double denA = 0.0;
    double denB = 0.0;
    for (int y = yStart; y < yEnd; y++) {
      final rowA = y * size;
      final rowB = (y + dy) * size + dx;
      for (int x = xStart; x < xEnd; x++) {
        final da = a[rowA + x] - meanA;
        final db = b[rowB + x] - meanB;
        num += da * db;
        denA += da * da;
        denB += db * db;
      }
    }
    if (denA < 1e-6 && denB < 1e-6) return 1.0;
    if (denA < 1e-6 || denB < 1e-6) return 0.0;
    return (num / (math.sqrt(denA) * math.sqrt(denB))).clamp(0.0, 1.0);
  }

  static double _hsvSimilarity(img.Image a, img.Image b) {
    final histA = _computeCenterWeightedHsvHist(a);
    final histB = _computeCenterWeightedHsvHist(b);
    double bhatt = 0.0;
    for (int i = 0; i < histA.length; i++) {
      bhatt += math.sqrt(histA[i] * histB[i]);
    }
    return bhatt.clamp(0.0, 1.0);
  }

  static List<double> _computeCenterWeightedHsvHist(img.Image source) {
    const int size = 40;
    final resized = img.copyResize(source, width: size, height: size);
    // 18 hue bins + 6 saturation bins + 6 value bins = 30 bins
    final bins = List<double>.filled(30, 0.0);
    double totalWeight = 0.0;

    for (int y = 0; y < size; y++) {
      final inCenterY = y >= 10 && y < 30;
      for (int x = 0; x < size; x++) {
        final inCenterX = x >= 10 && x < 30;
        final w = (inCenterX && inCenterY) ? 2.0 : 0.75;

        final p = resized.getPixel(x, y);
        final r = p.r / 255.0;
        final g = p.g / 255.0;
        final b = p.b / 255.0;

        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final delta = maxC - minC;

        final v = maxC;
        final s = maxC > 1e-6 ? delta / maxC : 0.0;
        double h = 0.0;
        if (delta > 1e-6) {
          if (maxC == r) {
            h = ((g - b) / delta) % 6.0;
          } else if (maxC == g) {
            h = (b - r) / delta + 2.0;
          } else {
            h = (r - g) / delta + 4.0;
          }
          h *= 60.0;
          if (h < 0) h += 360.0;
        }

        // Only count hue strongly when pixel has noticeable color saturation
        if (s >= 0.14 && v >= 0.12) {
          final hBin = (h * 18 ~/ 360).clamp(0, 17);
          bins[hBin] += w * 1.4;
          totalWeight += w * 1.4;
        }
        final sBin = (s * 6).floor().clamp(0, 5);
        final vBin = (v * 6).floor().clamp(0, 5);
        bins[18 + sBin] += w * 0.4;
        bins[24 + vBin] += w * 0.4;
        totalWeight += w * 0.8;
      }
    }

    if (totalWeight > 0) {
      for (int i = 0; i < bins.length; i++) {
        bins[i] /= totalWeight;
      }
    }
    return bins;
  }
}
