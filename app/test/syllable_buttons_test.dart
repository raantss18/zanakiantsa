import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/activities/letters.dart';

void main() {
  // Revue des écrans du 2026-12-07 : au format téléphone (360 dp utiles), les boutons 1 à 4 passaient sur deux rangées.
  test('les quatre boutons tiennent sur une rangée de téléphone, sans passer sous 64 dp', () {
    for (final w in [300.0, 360.0, 392.0, 768.0]) {
      final s = syllableButtonSize(w);
      expect(s, inInclusiveRange(64, 84));
      if (w >= 4 * 64 + 36) expect(4 * s + 36, lessThanOrEqualTo(w));
    }
  });
}
