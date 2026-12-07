import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/l10n/l10n.dart';

void main() {
  // Revue des écrans du 2026-12-07 : l'espace parent écrivait « 0 minutes », la carte « 0 étapes ».
  test('0 et 1 au singulier en français, 1 seul en anglais', () {
    appLang = 'fr';
    expect([singular(0), singular(1), singular(2)], [true, true, false]);
    appLang = 'en';
    expect([singular(0), singular(1), singular(2)], [false, true, false]);
    appLang = 'fr';
  });
}
