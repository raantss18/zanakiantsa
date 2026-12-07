import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/theme.dart';

void main() {
  // Revue des écrans du 2026-12-07 : un nombre déjà essayé n'était que gris (la couleur seule, CLAUDE.md règle 11).
  testWidgets('un nombre déjà essayé est barré, pas seulement gris', (tester) async {
    Widget button(bool tried) => MaterialApp(home: Scaffold(body: Center(child: NumberButton(value: 2, onPressed: null, tried: tried))));
    await tester.pumpWidget(button(false));
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    await tester.pumpWidget(button(true));
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
