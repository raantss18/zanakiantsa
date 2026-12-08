import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/home.dart';

void main() {
  // Émulateur SM-X135G, 2026-12-08 : « Lire et écrire » sur deux lignes poussait le bouton de la carte hors du cadre.
  testWidgets('carte large : un nom sur deux lignes rétrécit au lieu de déborder', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 220,
            height: 300,
            child: wideCardColumn(
              icon: const SizedBox(width: 104, height: 104),
              name: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 160,
                  child: Text('Lire et écrire', maxLines: 2, style: TextStyle(fontSize: 29, height: 1.4)),
                ),
              ),
              bar: const SizedBox(height: 24),
              action: const SizedBox(width: 96, height: 96),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(t.getBottomRight(find.byType(Text)).dy, lessThanOrEqualTo(t.getBottomRight(find.byType(Column)).dy));
  });
}
