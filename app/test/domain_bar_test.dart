import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/parent/dashboard.dart';

void main() {
  // Revue des écrans du 2026-12-07 (format téléphone, texte à 115 %) : « 0 / 109 » passait sur deux lignes.
  testWidgets('le compte d\'un domaine reste sur une ligne', (tester) async {
    tester.view.physicalSize = const Size(330, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.15)),
        child: Scaffold(body: DomainBar(label: 'Les nombres', done: 0, total: 109)),
      ),
    ));
    final text = find.text('0 / 109');
    final h = tester.getSize(text).height;
    final line = tester.getSize(find.text('Les nombres')).height;
    expect(h, lessThanOrEqualTo(line * 1.2));
  });
}
