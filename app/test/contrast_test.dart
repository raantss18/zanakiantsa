import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/theme.dart';
import 'package:zanakiantsa/ui/universe.dart';

/// Lisibilité (WCAG 2.x, texte ≥ 4,5:1) : un texte sur fond jaune ne se lisait pas (Antsa, 2026-11-15). Ce test garde
/// toutes les couleurs de texte posées sur une couleur, et refuse le blanc sur les jaunes et l'or dans le code.
void main() {
  test('les fonds colorés de l\'app ont un texte lisible', () {
    final pairs = {
      'bulle d\'aide': (helpBubble, ink),
      'pastille Nouveau / Rappel': (Brand.yellow, textOn(Brand.yellow)),
      'bouton Reprendre': (green, Colors.white),
      'carte blanche': (surface, ink),
    };
    for (final MapEntry(key: name, value: (bg, fg)) in pairs.entries) {
      expect(contrastRatio(bg, fg), greaterThanOrEqualTo(4.5), reason: name);
    }
  });

  test('textOn choisit toujours un texte lisible sur les jaunes et l\'or', () {
    for (final bg in [Brand.yellow, gold, helpBubble, const Color(0xFFFFC83D), const Color(0xFFF7B42C)]) {
      expect(textOn(bg), ink, reason: bg.toString());
      expect(contrastRatio(bg, textOn(bg)), greaterThanOrEqualTo(4.5), reason: bg.toString());
    }
  });

  test('chaque monde : texte sur bouton, accent sur carte blanche', () {
    for (var age = 5; age <= 18; age++) {
      for (final boy in [true, false, null]) {
        for (final u in worldsFor(age, boy)) {
          expect(contrastRatio(u.primary, u.onPrimary), greaterThanOrEqualTo(4.5), reason: '${u.id} bouton');
          expect(contrastRatio(surface, u.onCard), greaterThanOrEqualTo(4.5), reason: '${u.id} carte');
        }
      }
    }
  });

  test('jamais de texte blanc juste après un fond jaune ou or dans le code', () {
    final yellow = RegExp(r'(Brand\.yellow|\bgold\b|helpBubble|soleil|0xFFFFC83D|0xFFF7B42C|0xFFFFF4DE)');
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (!yellow.hasMatch(l) || !RegExp(r'(backgroundColor:|color:)').hasMatch(l) || l.contains('Border')) continue;
        if (l.contains('Icon(')) continue;
        // Le texte posé sur ce fond, dans les lignes qui suivent.
        for (var j = i; j < (i + 6).clamp(0, lines.length); j++) {
          if (RegExp(r'Text\(|TextStyle\(').hasMatch(lines[j]) && lines[j].contains('Colors.white')) {
            bad.add('${f.path}:${j + 1}');
          }
        }
      }
    }
    expect(bad, isEmpty);
  });

  // Dessins de sciences (ADR 0107, WCAG 1.4.11 : éléments graphiques ≥ 3:1) : chaque partie se détache de son fond par
  // son contour (la couleur assombrie, comme dans le code), et l'anneau doré par son bord brun.
  test('les contours des dessins et l\'anneau doré se voient sur leur fond', () {
    Color edge(Color c, double t) => Color.lerp(c, Colors.black, t)!;
    const skin = Color(0xFFF2DCC8), xray = Color(0xFFDCE7EE), scrotum = Color(0xFFF3D9CF);
    final parts = <String, (Color, Color, double)>{
      for (final (n, c) in [
        ('cerveau', 0xFFF4B6C2), ('poumons', 0xFFF19C9C), ('foie', 0xFFA0453A), ('gros intestin', 0xFFC98552),
        ('intestin grêle', 0xFFF6C99A), ('estomac', 0xFFF0A868), ('œsophage', 0xFFE59A6E), ('cœur', 0xFFD32F2F),
        ('nerfs', 0xFFF2C94C), ('moelle', 0xFFE0A526), ('essayé', 0xFFBFC7C1),
      ])
        n: (Color(c), skin, 0.45),
      'os': (const Color(0xFFF7F0DE), xray, 0.5),
      'os essayé': (const Color(0xFFBFC7C1), xray, 0.5),
      for (final (n, c) in [
        ('vagin', 0xFFEF9A9A), ('trompes', 0xFFF4A6B0), ('utérus', 0xFFE57373), ('ovaires', 0xFFF6C177),
        ('spermiductes', 0xFF7986CB), ('prostate', 0xFFB98A5E), ('planche essayé', 0xFFBFC7C1),
      ])
        n: (Color(c), surface, 0.4),
      'testicules': (const Color(0xFFE8B4C8), scrotum, 0.4),
      'pénis': (const Color(0xFFE6A6A0), scrotum, 0.4),
    };
    for (final MapEntry(key: n, value: (c, bg, t)) in parts.entries) {
      expect(contrastRatio(edge(c, t), bg), greaterThanOrEqualTo(3), reason: n);
    }
    for (final bg in [surface, skin, xray]) {
      expect(contrastRatio(goldEdge, bg), greaterThanOrEqualTo(3), reason: 'anneau sur $bg');
    }
    final cell = {
      'paroi': (const Color(0xFF558B2F), surface),
      'membrane': (const Color(0xFFC2185B), surface),
      'vacuole': (const Color(0xFF4E7FA0), const Color(0xFFEFF7E1)),
      'chloroplaste': (const Color(0xFF2E7D32), const Color(0xFFEFF7E1)),
      'bactérie': (const Color(0xFFA1887F), surface),
      'vessie': (const Color(0xFF99883F), surface),
    };
    for (final MapEntry(key: n, value: (c, bg)) in cell.entries) {
      expect(contrastRatio(c, bg), greaterThanOrEqualTo(3), reason: n);
    }
  });
}
