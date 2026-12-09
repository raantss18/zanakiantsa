import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Histoire-géographie (demande d'Antsa du 2026-12-09 : « complète les cours ») : chaque classe du CP à la Terminale a
/// ses leçons, et dès le CE1 au moins une sur Madagascar (choix d'Antsa du 2026-11-29, ADR 0087).
void main() {
  test('histoire-géographie : des leçons dans chaque classe, Madagascar dès le CE1', () {
    final theme = jsonDecode(File('assets/content/explorer.json').readAsStringSync()) as Map;
    final skills = [for (final s in theme['competences'] as List) s as Map];
    // Les programmes d'histoire-géographie (et « questionner le monde » au cycle 2) ; « univers-distances » relève de la
    // physique.
    const hg = {'c2qm', 'c3hg', 'mg', 'c4', 'hg2de', 'hg1re', 'hgtle'};
    final byClass = <String, List<Map>>{};
    for (final s in skills) {
      if (!hg.contains((s['programme'] as Map)['source']) || s['id'] == 'univers-distances') continue;
      byClass.putIfAbsent(s['niveau'] as String, () => []).add(s);
    }
    const classes = ['CP', 'CE1', 'CE2', 'CM1', 'CM2', '6e', '5e', '4e', '3e', '2de', '1re', 'Terminale'];
    for (final c in classes) {
      final l = byClass[c] ?? const [];
      expect(l.length, greaterThanOrEqualTo(c == 'CP' ? 1 : 2), reason: c);
      if (c != 'CP') {
        expect(l.any((s) => '${s['id']}'.contains('madagascar') || (s['programme'] as Map)['source'] == 'mg'), isTrue, reason: c);
      }
    }
  });
}
