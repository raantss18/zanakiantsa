import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/progress_map.dart';

// « Ma carte » : le nom d'une étape était coupé sur deux lignes (« Comment se déplacent les ani… », revue des écrans du
// 2026-12-07, tablette B en paysage). Chaque nom de leçon, dans la vraie police, doit tenir dans l'étiquette sur
// tablette, carte de 560 et de 640 dp de large (padding de 8 de chaque côté, comme `_Node`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Andika')
      ..addFont(rootBundle.load('assets/fonts/Andika-Bold.ttf'));
    await loader.load();
  });

  List<String> titles() {
    final out = <String>[];
    void walk(Object? o) {
      if (o is Map) {
        if (o['titre'] is String && o['niveau'] is String) out.add(o['titre'] as String);
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    for (final f in Directory('assets/content').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(jsonDecode(f.readAsStringSync()));
    }
    return out;
  }

  test('sur tablette, chaque nom de leçon tient en entier', () {
    final all = titles();
    expect(all.length, greaterThan(100));
    final cut = [
      for (final s in all)
        if ((TextPainter(
              text: TextSpan(text: s, style: const TextStyle(fontFamily: 'Andika', fontSize: 15, fontWeight: FontWeight.w700)),
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              maxLines: mapLabelLines(640),
            )..layout(maxWidth: mapLabelWidth(560) - 16))
            .didExceedMaxLines)
          s,
    ];
    expect(cut, isEmpty);
  });
}
