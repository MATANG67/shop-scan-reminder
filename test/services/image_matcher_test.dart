import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shop_scan_reminder/services/image_matcher.dart';

Uint8List _makeSolidGradientPng(int rBase, int gBase, int bBase, {int delta = 0}) {
  final image = img.Image(width: 64, height: 64);
  for (int y = 0; y < 64; y++) {
    for (int x = 0; x < 64; x++) {
      final r = (rBase + x ~/ 4 + delta).clamp(0, 255);
      final g = (gBase + y ~/ 4 + delta).clamp(0, 255);
      final b = (bBase + delta).clamp(0, 255);
      image.setPixelRgba(x, y, r, g, b, 255);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  group('ImageMatcher', () {
    test('identical images score >= 0.95 and match', () async {
      final bytes = _makeSolidGradientPng(200, 80, 40);
      final result = await ImageMatcher.compareBytes(bytes, bytes);
      expect(result.score, greaterThanOrEqualTo(0.95));
      expect(result.isMatch, isTrue);
    });

    test('slightly brightness-shifted same image matches', () async {
      final ref = _makeSolidGradientPng(180, 90, 40);
      final cand = _makeSolidGradientPng(180, 90, 40, delta: 8);
      final result = await ImageMatcher.compareBytes(ref, cand);
      expect(result.score, greaterThanOrEqualTo(ImageMatcher.defaultThreshold));
      expect(result.isMatch, isTrue);
    });

    test('completely different colors/pattern does not match', () async {
      final ref = _makeSolidGradientPng(220, 20, 20);
      final other = img.Image(width: 64, height: 64);
      for (int y = 0; y < 64; y++) {
        for (int x = 0; x < 64; x++) {
          other.setPixelRgba(x, y, 10, 40, (240 - x).clamp(0, 255), 255);
        }
      }
      final cand = Uint8List.fromList(img.encodePng(other));
      final result = await ImageMatcher.compareBytes(ref, cand);
      expect(result.score, lessThan(ImageMatcher.defaultThreshold));
      expect(result.isMatch, isFalse);
    });

    test('handles empty/corrupt bytes and missing files gracefully', () async {
      final empty = await ImageMatcher.compareBytes(Uint8List(0), Uint8List(0));
      expect(empty.score, 0.0);
      expect(empty.isMatch, isFalse);

      final corrupt = await ImageMatcher.compareBytes(
        Uint8List.fromList([1, 2, 3]),
        Uint8List.fromList([4, 5, 6]),
      );
      expect(corrupt.score, 0.0);
      expect(corrupt.isMatch, isFalse);

      final missing = await ImageMatcher.compareFiles(
        '/non/existent/file.png',
        Uint8List.fromList([1, 2, 3]),
      );
      expect(missing.score, 0.0);
      expect(missing.isMatch, isFalse);
    });
  });
}
