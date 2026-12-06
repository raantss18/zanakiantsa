import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/activities/arm.dart';
import 'package:zanakiantsa/activities/explore.dart';
import 'package:zanakiantsa/activities/figure.dart';
import 'package:zanakiantsa/activities/inside.dart';

// Le squelette et les organes (ADR 0101), sur la SM-X135G en portrait (≈ 430 × 620 dp), en paysage (≈ 740 × 370 dp)
// et sur un petit écran : chaque partie se touche en son milieu, les articulations dans un rond de 48 dp.
void main() {
  for (final vue in insideViews.keys) {
    for (final size in const [Size(430, 620), Size(740, 370), Size(300, 560), Size(430, 420)]) {
      final pieces = insidePieces(vue, size), anchors = insideAnchors(vue, size);

      test('$vue : chaque partie se touche en son milieu, de chaque côté ($size)', () {
        expect(pieces.keys.toSet(), insideViews[vue]!.keys.toSet());
        expect(anchors.keys.toSet(), insideViews[vue]!.keys.toSet());
        for (final MapEntry(key: k, value: points) in anchors.entries) {
          for (final at in points) {
            expect(pieces[k]!.any((p) => p.contains(at)), isTrue, reason: '$k : le repère est sur la partie');
            expect(insideHit(vue, size, at), k, reason: '$k en $at');
          }
        }
      });

      test('$vue : tout tient dans la zone, loin du corps rien ($size)', () {
        for (final MapEntry(key: k, value: list) in pieces.entries) {
          for (final p in list) {
            final b = p.getBounds();
            expect(b.left >= 0 && b.top >= 0 && b.right <= size.width && b.bottom <= size.height, isTrue, reason: k);
          }
        }
        expect(insideHit(vue, size, const Offset(3, 3)), isNull);
      });
    }
  }

  test('les organes et les os restent dans la silhouette du corps', () {
    const size = Size(430, 620);
    final body = bodyPaths(size).values;
    for (final vue in ['squelette', 'organes', 'nerveux']) {
      for (final MapEntry(key: k, value: points) in insideAnchors(vue, size).entries) {
        for (final at in points) {
          expect(body.any((b) => b.contains(at)), isTrue, reason: '$vue/$k');
        }
      }
    }
  });

  test('une articulation se touche à 16 dp de son centre, même posée sur un os', () {
    const size = Size(430, 620);
    final anchors = insideAnchors('squelette', size);
    for (final j in skeletonJoints) {
      for (final c in anchors[j]!) {
        for (final d in const [Offset(16, 0), Offset(-16, 0), Offset(0, 16), Offset(0, -16)]) {
          expect(insideHit('squelette', size, c + d), j, reason: '$j à $d');
        }
      }
    }
  });

  test("l'œsophage et la bouche se touchent un peu à côté, sans prendre le cœur ni les poumons", () {
    const size = Size(430, 620);
    final a = insideAnchors('organes', size);
    expect(insideHit('organes', size, a['oesophage']!.first + const Offset(-4, 0)), 'oesophage');
    expect(insideHit('organes', size, a['bouche']!.first + const Offset(18, 0)), 'bouche');
    expect(insideHit('organes', size, a['coeur']!.first), 'coeur');
    for (final l in a['poumons']!) {
      expect(insideHit('organes', size, l), 'poumons');
    }
  });

  // ADR 0102 : le bras qu'on plie. Le muscle qui se contracte raccourcit et gonfle.
  for (final size in const [Size(430, 620), Size(740, 370), Size(300, 560)]) {
    for (final bend in const [0.0, 0.35, 0.7, 1.0]) {
      test('bras plié à $bend : chaque partie se touche et tient dans la zone ($size)', () {
        final pieces = armPieces(size, bend: bend);
        for (final MapEntry(key: k, value: points) in armAnchors(size, bend: bend).entries) {
          for (final at in points) {
            expect(armHit(size, at, bend: bend), k, reason: '$k en $at');
          }
        }
        for (final MapEntry(key: k, value: list) in pieces.entries) {
          final b = list.first.getBounds();
          expect(b.left >= 0 && b.top >= 0 && b.right <= size.width && b.bottom <= size.height, isTrue, reason: k);
        }
      });
    }
  }

  test('plier le bras gonfle le biceps et amincit le triceps ; le tendre fait le contraire', () {
    const size = Size(430, 620);
    double area(String n, double bend) {
      final b = armPieces(size, bend: bend)[n]!.first.getBounds();
      return b.width * b.height;
    }

    double length(String n, double bend) {
      final b = armPieces(size, bend: bend)[n]!.first.getBounds();
      return b.longestSide;
    }

    expect(length('biceps', 1), lessThan(length('biceps', 0)));
    expect(armAnchors(size, bend: 1)['biceps']!.first.dy, lessThan(armAnchors(size, bend: 0)['biceps']!.first.dy));
    expect(area('triceps', 0), greaterThan(area('triceps', 1) * 0.9));
  });

  test('le doigt plie le bras : tendu à droite du coude, plié au-dessus', () {
    const size = Size(430, 620);
    final elbow = armAnchors(size)['coude']!.first;
    expect(armBendAt(size, elbow + const Offset(100, 0)), closeTo(0, 0.01));
    expect(armBendAt(size, elbow + const Offset(0, -100)), closeTo(90 / armMaxAngle, 0.01));
    expect(armBendAt(size, elbow + const Offset(-100, -10)), 1);
    expect(armBendAt(size, elbow + const Offset(100, 40)), 0);
  });

  testWidgets('le bras se dessine tendu et plié', (t) async {
    final key = GlobalKey();
    for (final bend in const [0.0, 1.0]) {
      await t.pumpWidget(
        Center(
          child: RepaintBoundary(
            key: key,
            child: Container(
              color: Colors.white,
              width: 430,
              height: 620,
              child: CustomPaint(painter: InsidePainter('bras', const {}, null, bend: bend)),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      const dir = String.fromEnvironment('BODY_PNG');
      if (dir.isNotEmpty) {
        await t.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/bras-plie-$bend.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
  });

  // Le dessin se fait sans erreur dans tous les états ; avec --dart-define=BODY_PNG=<dossier>, l'image est écrite.
  for (final vue in insideViews.keys) {
    for (final girl in [false, true]) {
      testWidgets('$vue se dessine (${girl ? 'fille' : 'garçon'}), parties essayées et partie montrée', (t) async {
        final key = GlobalKey();
        final names = insideViews[vue]!.keys.toList();
        final states = [
          (<String>{}, null),
          ({names[0], names[3], names.last}, names[1]),
          (names.toSet(), names[2]),
          for (final n in names) (<String>{}, n),
        ];
        var i = 0;
        for (final (tried, target) in states) {
          await t.pumpWidget(
            Center(
              child: RepaintBoundary(
                key: key,
                child: Container(
                  color: Colors.white,
                  width: 430,
                  height: 620,
                  child: CustomPaint(painter: InsidePainter(vue, tried, target, girl: girl)),
                ),
              ),
            ),
          );
          expect(t.takeException(), isNull);
          const dir = String.fromEnvironment('BODY_PNG');
          if (dir.isNotEmpty && i < 3) {
            await t.runAsync(() async {
              final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
              File('$dir/$vue-${girl ? 'fille' : 'garcon'}-$i.png').writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          }
          i++;
        }
      });
    }
  }

  // ADR 0103 et 0104 : le corps et la cellule comme figure d'une question de sciences, organes mis en valeur, fille ou garçon.
  for (final girl in [false, true]) {
    testWidgets('figure « corps » au-dessus d\'une question (${girl ? 'fille' : 'garçon'})', (t) async {
      final key = GlobalKey();
      for (final (name, spec) in [
        ('digestion', {'type': 'corps', 'vue': 'organes', 'montre': ['bouche', 'estomac', 'intestin-grele']}),
        ('coeur', {'type': 'corps', 'vue': 'organes', 'montre': ['coeur']}),
        ('bras', {'type': 'corps', 'vue': 'bras', 'plie': 0.8, 'montre': ['biceps']}),
        ('nerveux', {'type': 'corps', 'vue': 'nerveux', 'montre': ['yeux', 'cerveau']}),
        for (final sorte in ['animale', 'vegetale', 'bacterie', 'deux']) ('cellule-$sorte', {'type': 'cellule', 'sorte': sorte}),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: key,
                child: Container(color: Colors.white, width: 480, child: QuizFigure(spec, girl: girl)),
              ),
            ),
          ),
        );
        expect(t.takeException(), isNull);
        // Ce qui se voit (le haut du corps pour les organes) laisse la place à la question sur la tablette.
        final box = t.getSize(find.byType(spec['type'] == 'cellule' ? AspectRatio : ClipRect).last);
        expect(box.height, lessThanOrEqualTo(220), reason: '$name : laisse la place à la question');
        expect(box.height, greaterThan(120), reason: name);
        const dir = String.fromEnvironment('BODY_PNG');
        if (dir.isNotEmpty) {
          await t.runAsync(() async {
            final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/figure-$name-${girl ? 'fille' : 'garcon'}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }
      }
    });
  }
}
