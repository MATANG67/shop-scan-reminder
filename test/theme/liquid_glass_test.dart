import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_scan_reminder/theme/liquid_glass.dart';

void main() {
  group('Liquid Glass widgets', () {
    testWidgets('renders AuroraBackground, LiquidGlassCard, and ScanProgressRing',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuroraBackground(
              child: Center(
                child: LiquidGlassCard(
                  onTap: () => tapped = true,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Matang chocolate'),
                      SizedBox(width: 12),
                      ScanProgressRing(scanned: 2, quantity: 11),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Matang chocolate'), findsOneWidget);
      expect(find.text('2/11'), findsOneWidget);

      await tester.tap(find.text('Matang chocolate'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('LiquidGlassPill renders label and handles tap', (tester) async {
      bool selected = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LiquidGlassPill(
              label: 'ME biscuits',
              selected: false,
              onTap: () => selected = true,
            ),
          ),
        ),
      );
      expect(find.text('ME biscuits'), findsOneWidget);
      await tester.tap(find.text('ME biscuits'));
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    });
  });
}
