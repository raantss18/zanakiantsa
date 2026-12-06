import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/session.dart';

// Carte de fin d'une activité : en paysage, en une colonne, elle dépassait le bas de l'écran et les noms des boutons
// étaient coupés (revue des écrans, 2026-12-07, tablette B en paysage). Hauteurs reprises de la capture : titre,
// étoiles, épisode, vidéos ; boutons ronds de 104 dp avec leur nom et leur détail.
void main() {
  Future<void> pump(WidgetTester t, Size screen) async {
    t.view.physicalSize = screen;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          const SizedBox(height: 100), // la barre du haut de la séance
          Expanded(
            child: EndCardLayout(
              info: const [SizedBox(height: 56), SizedBox(height: 102), SizedBox(height: 96), SizedBox(height: 66)],
              buttons: [
                for (final k in ['continuer', 'accueil']) SizedBox(key: Key(k), width: 104, height: 150),
              ],
            ),
          ),
        ]),
      ),
    ));
  }

  testWidgets('tablette B en paysage : les deux boutons entiers à l\'écran, à droite du message', (t) async {
    await pump(t, const Size(1006, 600));
    for (final k in ['continuer', 'accueil']) {
      final r = t.getRect(find.byKey(Key(k)));
      expect(r.bottom, lessThanOrEqualTo(600), reason: k);
      expect(r.left, greaterThan(503), reason: '$k à droite');
    }
  });

  testWidgets('portrait : les boutons restent sous le message', (t) async {
    await pump(t, const Size(457, 766));
    final a = t.getRect(find.byKey(const Key('continuer')));
    final b = t.getRect(find.byKey(const Key('accueil')));
    expect(a.top, b.top, reason: 'côte à côte');
    expect(a.top, greaterThan(100 + 24 + 24 + 56 + 102 + 96 + 66), reason: 'sous le message');
  });
}
