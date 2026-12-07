import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/theme.dart';

void main() {
  // Vu le 2026-12-07 (émulateur au format de la SM-X135G, portrait) : sans hauteur à remplir, la zone de jeu se
  // réduisait à son contenu et l'activité des syllabes se collait à gauche de l'écran.
  testWidgets('la zone de jeu prend toute la largeur et centre l\'activité', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: PlayScroll(
          padding: EdgeInsets.all(16),
          child: Column(children: [SizedBox(key: Key('carte'), width: 100, height: 100)]),
        ),
      ),
    ));
    final screen = tester.getSize(find.byType(Scaffold));
    expect(tester.getCenter(find.byKey(const Key('carte'))).dx, closeTo(screen.width / 2, 0.5));
  });
}
