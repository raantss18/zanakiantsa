import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/home.dart';

void main() {
  // Revue des écrans du 2026-12-07 (format téléphone) : « Lire et écrire » passait sur trois lignes, la carte n'en
  // montre que deux et « écrire » disparaissait.
  test('le nom d\'un domaine tient en deux lignes à la largeur choisie', () {
    const style = TextStyle(fontSize: 25, letterSpacing: 0.5);
    for (final name in ['Lire et écrire', 'Les nombres', 'Le vivant', 'Le monde qui nous entoure']) {
      final w = nameWidth(name, style, TextScaler.noScaling, 90);
      final tp = TextPainter(text: TextSpan(text: name, style: style), textDirection: TextDirection.ltr, maxLines: 2)
        ..layout(maxWidth: w);
      expect(tp.didExceedMaxLines, isFalse, reason: name);
      expect(w, greaterThanOrEqualTo(90));
    }
  });
}
