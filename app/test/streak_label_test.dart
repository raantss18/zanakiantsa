import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/home.dart';

void main() {
  // Revue des écrans du 2026-12-07 : au format téléphone, la série seule s'écrivait « 2 », sans dire de quoi.
  test('la série dit « jours » sauf quand la rangée est partagée', () {
    expect(streakLabel(2, short: false), '2 jours');
    expect(streakLabel(2, short: true), '2');
  });
}
