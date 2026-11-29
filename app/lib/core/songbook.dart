/// « Mes partitions » (ADR 0085) : un recueil d'airs du domaine public, chacun en trois niveaux de plus en plus complets,
/// comme dans les méthodes : la mélodie seule (main droite), puis avec une basse à la main gauche, puis avec les accords.
/// Mélodies et harmonies mises en notes par l'app (aucune partition recopiée, CLAUDE.md règle 7).
library;

import 'piano.dart';

/// Un accord de l'accompagnement, nommé en français et en anglais, avec sa basse et sa position à la main gauche (près
/// du do3, pour que la main gauche reste en place).
class Chord {
  const Chord(this.fr, this.en, this.bass, this.voicing);
  final String fr, en;
  final String bass;
  final List<String> voicing;

  int get bassNote => parseNote(bass);
  List<int> get notes => [for (final n in voicing) parseNote(n)];
}

const chords = {
  'C': Chord('Do', 'C', 'do3', ['do3', 'mi3', 'sol3']),
  'F': Chord('Fa', 'F', 'fa3', ['do3', 'fa3', 'la3']),
  'G': Chord('Sol', 'G', 'sol2', ['si2', 'ré3', 'sol3']),
  'Am': Chord('La mineur', 'A minor', 'la2', ['la2', 'do3', 'mi3']),
};

/// Un air : la mélodie (notes et durées en temps) et un accord par demi-mesure (deux temps).
class Song {
  const Song(this.id, this.fr, this.en, this.source, this.melody, this.harmony);
  final String id, fr, en;

  /// D'où vient l'air (domaine public), écrit pour les parents.
  final String source;
  final List<(String, double)> melody;
  final List<String> harmony;

  String title(bool english) => english ? en : fr;
}

/// Les trois niveaux de chaque air.
const songLevels = ['main droite', 'avec la basse', 'avec les accords'];
const songLevelsEn = ['right hand', 'with the bass', 'with chords'];

/// Ce qu'il faut jouer à un moment de l'air : une ou plusieurs touches (la mélodie, et à gauche la basse ou l'accord
/// quand l'harmonie change), et la durée jusqu'au moment suivant.
class SongStep {
  const SongStep(this.melody, this.left, this.beats, {this.chord});
  final int melody;
  final List<int> left;
  final double beats;

  /// Le nom de l'accord qui commence ici (null : le même qu'avant).
  final Chord? chord;

  Set<int> get all => {melody, ...left};
}

/// Les étapes d'un air au niveau [level] (0, 1 ou 2).
List<SongStep> songSteps(Song s, int level) {
  final out = <SongStep>[];
  var t = 0.0;
  String? last;
  for (final (n, b) in s.melody) {
    final half = (t / 2).floor();
    final name = half < s.harmony.length ? s.harmony[half] : s.harmony.last;
    // L'accord change au début d'une demi-mesure, et seulement si une note de la mélodie y commence.
    final starts = (t % 2) == 0 && name != last;
    final c = chords[name]!;
    out.add(
      SongStep(
        parseNote(n),
        !starts || level == 0
            ? const []
            : (level == 1 ? [c.bassNote] : c.notes),
        b,
        chord: starts ? c : null,
      ),
    );
    if (starts) last = name;
    t += b;
  }
  return out;
}

List<(String, double)> _m(String notes) => [
  for (final tok in notes.split(' ').where((x) => x.isNotEmpty))
    tok.contains('/')
        ? (tok.split('/').first, double.parse(tok.split('/').last))
        : (tok, 1.0),
];

/// Le recueil, du plus facile au plus long. Chaque mesure fait 4 temps (vérifié par les tests).
final songbook = <Song>[
  Song(
    'clair-de-la-lune',
    'Au clair de la lune',
    'Au clair de la lune',
    'chanson traditionnelle française (XVIIIe siècle)',
    _m(
      'do4 do4 do4 ré4 mi4/2 ré4/2 do4 mi4 ré4 ré4 do4/4 '
      'do4 do4 do4 ré4 mi4/2 ré4/2 do4 mi4 ré4 ré4 do4/4 '
      'ré4 ré4 ré4 ré4 la3/2 la3/2 ré4 do4 si3 la3 sol3/4 '
      'do4 do4 do4 ré4 mi4/2 ré4/2 do4 mi4 ré4 ré4 do4/4',
    ),
    [
      'C',
      'C',
      'C',
      'G',
      'C',
      'G',
      'C',
      'C',
      'C',
      'C',
      'C',
      'G',
      'C',
      'G',
      'C',
      'C',
      'G',
      'G',
      'Am',
      'Am',
      'G',
      'G',
      'G',
      'G',
      'C',
      'C',
      'C',
      'G',
      'C',
      'G',
      'C',
      'C',
    ],
  ),
  Song(
    'ah-vous-dirai-je',
    'Ah ! vous dirai-je, maman',
    'Twinkle, Twinkle, Little Star',
    'air populaire français (XVIIIe siècle), varié par Mozart (K. 265)',
    _m(
      'do4 do4 sol4 sol4 la4 la4 sol4/2 fa4 fa4 mi4 mi4 ré4 ré4 do4/2 '
      'sol4 sol4 fa4 fa4 mi4 mi4 ré4/2 sol4 sol4 fa4 fa4 mi4 mi4 ré4/2 '
      'do4 do4 sol4 sol4 la4 la4 sol4/2 fa4 fa4 mi4 mi4 ré4 ré4 do4/2',
    ),
    [
      'C',
      'C',
      'F',
      'C',
      'F',
      'C',
      'G',
      'C',
      'C',
      'F',
      'C',
      'G',
      'C',
      'F',
      'C',
      'G',
      'C',
      'C',
      'F',
      'C',
      'F',
      'C',
      'G',
      'C',
    ],
  ),
  Song(
    'frere-jacques',
    'Frère Jacques',
    'Are You Sleeping, Brother John?',
    'canon traditionnel français',
    _m(
      'do4 ré4 mi4 do4 do4 ré4 mi4 do4 mi4 fa4 sol4/2 mi4 fa4 sol4/2 '
      'sol4/0.5 la4/0.5 sol4/0.5 fa4/0.5 mi4 do4 sol4/0.5 la4/0.5 sol4/0.5 fa4/0.5 mi4 do4 '
      'do4 sol3 do4/2 do4 sol3 do4/2',
    ),
    ['C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C', 'C'],
  ),
  Song(
    'ode-a-la-joie',
    'Ode à la joie',
    'Ode to Joy',
    'Beethoven, 9e symphonie (1824)',
    _m(
      'mi4 mi4 fa4 sol4 sol4 fa4 mi4 ré4 do4 do4 ré4 mi4 mi4/1.5 ré4/0.5 ré4/2 '
      'mi4 mi4 fa4 sol4 sol4 fa4 mi4 ré4 do4 do4 ré4 mi4 ré4/1.5 do4/0.5 do4/2',
    ),
    ['C', 'F', 'C', 'C', 'C', 'G', 'C', 'G', 'C', 'F', 'C', 'C', 'C', 'G', 'G', 'C'],
  ),
];

/// Étoiles d'un air : 3 sans erreur, 2 jusqu'à trois erreurs, 1 au-delà (on finit toujours, pas de punition, CLAUDE.md
/// règle 11). En mesure, une étoile de moins si le rythme n'est pas tenu.
int songStars(int errors, {bool rhythmKept = true}) {
  final base = errors == 0 ? 3 : (errors <= 3 ? 2 : 1);
  return rhythmKept ? base : (base - 1).clamp(1, 3);
}

/// Les étoiles gardées d'un air : « clair-de-la-lune:0=3,clair-de-la-lune:1=2 ».
Map<String, int> decodeSongStars(String? s) => {
  for (final part in (s ?? '').split(',').where((p) => p.contains('=')))
    part.split('=').first: int.tryParse(part.split('=').last) ?? 0,
};

String encodeSongStars(Map<String, int> m) =>
    [for (final e in m.entries) '${e.key}=${e.value}'].join(',');

/// Un niveau s'ouvre quand le précédent a au moins deux étoiles.
bool songLevelOpen(Map<String, int> stars, String song, int level) =>
    level == 0 || (stars['$song:${level - 1}'] ?? 0) >= 2;
