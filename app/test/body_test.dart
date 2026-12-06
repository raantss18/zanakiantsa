import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/activities/explore.dart';

// Le corps humain (ADR 0099) sur la SM-X135G (zone ≈ 430 × 420 dp) et en grand : chaque partie se touche, les petites
// même un peu à côté.
void main() {
  for (final size in const [Size(430, 420), Size(760, 600), Size(300, 560)]) {
    final paths = bodyPaths(size), anchors = bodyAnchors(size);

    test('chaque partie se touche en son milieu, de chaque côté ($size)', () {
      expect(anchors.keys.toSet(), bodyParts.keys.toSet());
      for (final MapEntry(key: k, value: points) in anchors.entries) {
        for (final at in points) {
          expect(paths[k]!.contains(at), isTrue, reason: '$k : le repère est sur la partie');
          expect(bodyHit(size, at), k, reason: k);
        }
      }
    });

    test('un doigt juste à côté du cou, d\'une main ou d\'un pied compte encore ($size)', () {
      final cou = paths['cou']!.getBounds();
      expect(bodyHit(size, Offset(cou.right + 6, cou.center.dy)), 'cou');
      final main = paths['mains']!.getBounds();
      expect(bodyHit(size, Offset(main.left - 5, anchors['mains']!.first.dy)), 'mains');
      expect(bodyHit(size, Offset(main.right + 5, anchors['mains']!.last.dy)), 'mains');
      final pied = paths['pieds']!.getBounds();
      expect(bodyHit(size, Offset(anchors['pieds']!.first.dx, pied.bottom + 4)), 'pieds');
    });

    test('loin du corps, et entre les deux mains à côté des jambes : rien ($size)', () {
      expect(bodyHit(size, const Offset(5, 5)), isNull);
      final a = anchors['mains']!, j = paths['jambes']!.getBounds();
      // Entre une main et la jambe, hors de la zone élargie de la main : rien (les deux mains n'ont pas une zone commune).
      final between = Offset((a.first.dx + j.left) / 2 + (j.left - a.first.dx) * 0.3, a.first.dy + 40);
      expect(bodyHit(size, between), anyOf(isNull, 'jambes'));
    });

    test('le corps tient dans sa zone ($size)', () {
      for (final p in paths.values) {
        final b = p.getBounds();
        expect(b.left >= 0 && b.top >= 0 && b.right <= size.width && b.bottom <= size.height, isTrue);
      }
    });
  }

  test('proportions d\'enfant : environ six têtes de haut, les mains au milieu des cuisses', () {
    final paths = bodyPaths(const Size(430, 420));
    final head = paths['tete']!.getBounds().height;
    final total = paths['pieds']!.getBounds().bottom - paths['tete']!.getBounds().top;
    expect(total / head, inInclusiveRange(4.8, 6.5));
    expect(paths['mains']!.getBounds().center.dy, lessThan(paths['jambes']!.getBounds().center.dy));
  });
}
