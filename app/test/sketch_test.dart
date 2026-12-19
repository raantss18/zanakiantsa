import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/sketch_view.dart';

void main() {
  group('dessins de l\'app tracés pendant le cours (ADR 0127)', () {
    final files = Directory('assets/art').listSync().whereType<File>().where((f) => f.path.endsWith('.svg')).toList();

    test('chaque image de assets/art se lit en entier : aucune forme perdue', () {
      expect(files.length, greaterThan(200));
      for (final f in files) {
        final svg = f.readAsStringSync();
        final expected = RegExp(r'<(path|circle|ellipse)\b').allMatches(svg).length;
        final shapes = parseSketch(svg);
        expect(shapes.length, expected, reason: f.path);
        expect(shapes.every((s) => s.length > 0), isTrue, reason: f.path);
      }
    });

    test('dessins propres à Zanaka (ADR 0130) : formes retraçables, dans la feuille de 36 × 36', () {
      final own = files.where((f) => f.uri.pathSegments.last.startsWith('zk-')).toList();
      expect(own.length, greaterThanOrEqualTo(13));
      for (final f in own) {
        final svg = f.readAsStringSync();
        final tags = RegExp(r'<([a-z]+)').allMatches(svg).map((m) => m[1]).toSet();
        expect(tags.difference({'svg', 'g', 'path', 'circle', 'ellipse'}), isEmpty, reason: f.path);
        for (final s in parseSketch(svg)) {
          final b = s.path.getBounds();
          expect(b.left >= -0.01 && b.top >= -0.01 && b.right <= 36.01 && b.bottom <= 36.01, isTrue,
              reason: '${f.path} : $b');
        }
      }
      // Les leçons qui n'avaient pas d'image qui convienne en ont une (TODO du 2026-12-11).
      for (final id in ['explorer/madagascar-symboles', 'explorer/regimes-totalitaires', 'nature/radioactivite',
          'nature/systeme-nerveux', 'compter/fractions-lire', 'compter/nombres-premiers', 'lire/subordonnees',
          'lire/connecteurs-logiques', 'motifs/motif-structure', 'compter/inequations-intervalles']) {
        expect(File('../content/$id.yaml').readAsStringSync(), contains('dessin: ["zk-'), reason: id);
      }
    });

    test('couleur du groupe, cercle, rotation', () {
      final shapes = parseSketch('<svg viewBox="0 0 36 36"><g fill="#3E721D"><circle cx="18" cy="18" r="9"/></g>'
          '<ellipse transform="rotate(90 18 18)" fill="#FFF" cx="18" cy="18" rx="10" ry="2"/></svg>');
      expect(shapes.length, 2);
      expect(shapes[0].color, const Color(0xFF3E721D));
      expect(shapes[0].path.getBounds().width, closeTo(18, 0.01));
      expect(shapes[1].color, const Color(0xFFFFFFFF));
      // L'ellipse couchée (20 × 4) est tournée d'un quart de tour : elle est debout.
      expect(shapes[1].path.getBounds().height, closeTo(20, 0.01));
      expect(shapes[1].path.getBounds().width, closeTo(4, 0.01));
    });

    test('se peint à tout moment du tracé', () {
      final shapes = parseSketch(files.first.readAsStringSync());
      for (final t in [0.0, 0.3, 0.6, 0.8, 1.0]) {
        final r = ui.PictureRecorder();
        paintSketch(Canvas(r), const Rect.fromLTWH(0, 0, 300, 200), shapes, t);
        r.endRecording();
      }
    });

    test('chaque leçon avec un dessin nomme des images qui existent', () {
      final lessons = Directory('../content').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.yaml'));
      for (final f in lessons) {
        final m = RegExp(r'^dessin: \[(.*)\]$', multiLine: true).firstMatch(f.readAsStringSync());
        if (m == null) continue;
        final codes = m[1]!.split(',').map((c) => c.trim().replaceAll('"', '')).toList();
        expect(codes.length, inInclusiveRange(1, 3), reason: f.path);
        for (final c in codes) {
          expect(File('assets/art/$c.svg').existsSync(), isTrue, reason: '${f.path} : $c');
        }
      }
    });

    testWidgets('animations réduites : rien ne bouge', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: SketchView(codes: ['2b50'])),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    });

    test('le temps de tracé suit le nombre d\'images', () {
      expect(sketchDuration(1), sketchPerImage);
      expect(sketchDuration(3), sketchPerImage * 3);
    });
  });
}
