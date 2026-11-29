import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/content/content.dart';
import 'package:zanakiantsa/l10n/l10n.dart';
import 'package:zanakiantsa/ui/universe.dart';

// ADR 0066 (demande d'Antsa, 2026-11-08 : « adapte à la catégorie d'âge »), revu par l'ADR 0090 (2026-11-29) : mondes
// enfantins de 5 à 10 ans, mondes d'adolescent de 11 à 14, mondes technologiques à partir de 15 ans.
void main() {
  test('tranches d\'âge', () {
    expect([for (final a in [4, 5, 10, 11, 14, 15, 17, 40]) bandForAge(a)],
        [Band.petits, Band.petits, Band.petits, Band.moyens, Band.moyens, Band.grands, Band.grands, Band.grands]);
  });

  test('les petits : trois mondes de leur genre ; ensuite, trois mondes mixtes de leur âge', () {
    expect(worldsFor(6, true).map((u) => u.id), ['robots', 'voitures', 'espace']);
    expect(worldsFor(6, false).map((u) => u.id), ['fees', 'mode', 'princesses']);
    // Jusqu'à 10 ans, les mondes enfantins (ADR 0090).
    expect(worldsFor(10, true).map((u) => u.id), ['robots', 'voitures', 'espace']);
    for (final boy in [true, false]) {
      expect(worldsFor(12, boy).map((u) => u.id), ['mars', 'studio', 'monde']);
      expect(worldsFor(16, boy).map((u) => u.id), ['codelab', 'orbite', 'recherche']);
    }
  });

  test('chaque monde a ses mots en français et en anglais, et tous ses dessins', () {
    final words = (jsonDecode(File('assets/content/univers.json').readAsStringSync()) as Map)['univers'] as Map;
    for (final u in universes) {
      final w = words[u.id] as Map?;
      expect(w, isNotNull, reason: u.id);
      expect(w!['tranche'], u.band.name, reason: u.id);
      expect((w['en'] as Map)['histoire'], hasLength((w['histoire'] as List).length), reason: u.id);
      for (final code in [u.mascot, u.container, u.scene.hero, ...u.objects, ...u.stickers, ...u.decor, ...u.scene.burst]) {
        expect(File('assets/art/$code.svg').existsSync(), isTrue, reason: '${u.id} : $code');
      }
      expect(u.stickers, hasLength(12), reason: u.id);
    }
  });

  test('le nom des domaines suit l\'âge : plus de « Lire et écrire » à 17 ans', () {
    Topic load(String id) => Topic(jsonDecode(File('assets/content/$id.json').readAsStringSync()) as Map<String, dynamic>);
    addTearDown(() {
      topicBand = 'petits';
      appLang = 'fr';
    });
    String name(String id, int age) {
      topicBand = bandForAge(age).name;
      return load(id).name;
    }

    expect([name('lire', 6), name('lire', 12), name('lire', 17)], ['Lire et écrire', 'Le français', 'Français']);
    expect([name('compter', 6), name('compter', 12), name('compter', 17)], ['Les nombres', 'Les maths', 'Mathématiques']);
    expect(name('code', 17), 'Informatique');
    expect(name('echecs', 17), 'Les échecs', reason: 'les échecs gardent leur nom à tout âge');
    appLang = 'en';
    expect([name('compter', 6), name('compter', 17)], ['Numbers', 'Mathematics']);
    expect(name('explorer', 16), 'History and geography');
  });
}
