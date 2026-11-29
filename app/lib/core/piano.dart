/// Le piano (ADR 0082, `docs/piano.md`) : noms des notes, portée, airs traditionnels. Aucun son ni dessin ici.
library;

import 'dart:math';

/// Noms français et anglais des douze demi-tons, à partir de do.
const noteNamesFr = [
  'do',
  'do♯',
  'ré',
  'ré♯',
  'mi',
  'fa',
  'fa♯',
  'sol',
  'sol♯',
  'la',
  'la♯',
  'si',
];
const noteNamesEn = [
  'C',
  'C♯',
  'D',
  'D♯',
  'E',
  'F',
  'F♯',
  'G',
  'G♯',
  'A',
  'A♯',
  'B',
];

const _byName = {
  'do': 0,
  're': 2,
  'ré': 2,
  'mi': 4,
  'fa': 5,
  'sol': 7,
  'la': 9,
  'si': 11,
};

/// « do4 » → 60 (do du milieu du clavier), « fa#3 » → 54, « sib4 » → 70.
int parseNote(String s) {
  final m = RegExp(r'^(do|ré|re|mi|fa|sol|la|si)([#♯b♭]?)(-?\d)$')
      .firstMatch(s.trim());
  if (m == null) throw FormatException('note inconnue « $s »');
  final alt = switch (m[2]) {
    '#' || '♯' => 1,
    'b' || '♭' => -1,
    _ => 0,
  };
  return 12 * (int.parse(m[3]!) + 1) + _byName[m[1]]! + alt;
}

/// Nom d'une note (sans l'octave), en français ou en anglais.
String noteName(int midi, {bool english = false}) =>
    (english ? noteNamesEn : noteNamesFr)[midi % 12];

/// Touche noire ?
bool isBlack(int midi) => const {1, 3, 6, 8, 10}.contains(midi % 12);

/// Fréquence (la 440 Hz).
double frequency(int midi) => 440 * pow(2, (midi - 69) / 12).toDouble();

/// Place d'une note blanche sur la portée en clé de sol, en demi-interlignes depuis la ligne du bas (mi4 = 0, fa4 = 1,
/// sol4 = 2 … ; do4 = -2, sur une ligne supplémentaire). Les touches noires prennent la place de la blanche d'en dessous.
int trebleStep(int midi) {
  const steps = [
    0,
    0,
    1,
    1,
    2,
    3,
    3,
    4,
    4,
    5,
    5,
    6,
  ]; // do, do♯, ré… dans l'octave, en notes blanches
  final octave = midi ~/ 12 - 1;
  return (octave - 4) * 7 + steps[midi % 12] - 2;
}

/// Une note d'air : hauteur et durée en temps (1 = noire, 2 = blanche, 4 = ronde).
typedef MelodyNote = (int midi, double beats);

/// Airs traditionnels du domaine public, mis en notes par l'app en position de do (do4 à sol4), main droite
/// (docs/piano.md). Seulement le début de chaque air, pour tenir dans cinq doigts.
final Map<String, List<MelodyNote>> melodies = {
  // Au clair de la lune (traditionnel) : do do do ré mi — ré — do mi ré ré do —
  'clair-de-la-lune': [
    for (final (n, d) in const [
      ('do4', 1),
      ('do4', 1),
      ('do4', 1),
      ('ré4', 1),
      ('mi4', 2),
      ('ré4', 2),
      ('do4', 1),
      ('mi4', 1),
      ('ré4', 1),
      ('ré4', 1),
      ('do4', 4),
    ])
      (parseNote(n), d.toDouble()),
  ],
  // Frère Jacques (traditionnel) : do ré mi do, do ré mi do, mi fa sol —, mi fa sol —
  'frere-jacques': [
    for (final (n, d) in const [
      ('do4', 1),
      ('ré4', 1),
      ('mi4', 1),
      ('do4', 1),
      ('do4', 1),
      ('ré4', 1),
      ('mi4', 1),
      ('do4', 1),
      ('mi4', 1),
      ('fa4', 1),
      ('sol4', 2),
      ('mi4', 1),
      ('fa4', 1),
      ('sol4', 2),
    ])
      (parseNote(n), d.toDouble()),
  ],
};

/// Les deux phrases de chaque air (indices de début et de fin dans [melodies]) : on apprend un air phrase par phrase,
/// puis en entier, comme au cours de piano.
const melodyPhrases = {
  'clair-de-la-lune': [(0, 6), (6, 11)],
  'frere-jacques': [(0, 8), (8, 14)],
};

/// Les notes d'une cible d'air : « clair-de-la-lune » (tout l'air), « clair-de-la-lune:1 » (1re phrase), « …:2 ».
List<MelodyNote> melodyOf(String cible) {
  final [id, ...part] = cible.split(':');
  final all = melodies[id]!;
  if (part.isEmpty) return all;
  final (from, to) = melodyPhrases[id]![int.parse(part.first) - 1];
  return all.sublist(from, to);
}

/// Titres des airs.
const melodyTitles = {
  'clair-de-la-lune': ('Au clair de la lune', 'Au clair de la lune'),
  'frere-jacques': ('Frère Jacques', 'Are You Sleeping, Brother John?'),
};

/// Ce que l'enfant doit jouer pour une question, selon le mode de la compétence :
/// - `trouver` : une note, à n'importe quelle octave (on compare le nom) ;
/// - `suite` : une suite de notes, dans l'ordre ;
/// - `lire` : une note montrée sur la portée, à la bonne hauteur ;
/// - `air` : un air entier, dans l'ordre.
class PianoTask {
  PianoTask(this.mode, this.notes);
  final String mode;
  final List<int> notes;

  /// Une touche jouée est-elle la bonne pour la note [i] ?
  bool accepts(int i, int midi) =>
      mode == 'trouver' ? midi % 12 == notes[i] % 12 : midi == notes[i];
}

/// La tâche d'une cible du contenu (`parametres.cibles`) : des notes séparées par des espaces (« do4 ré4 mi4 »), ou
/// l'identifiant d'un air (mode `air`).
PianoTask pianoTask(String mode, String cible) => PianoTask(
      mode,
      mode == 'air' ? [for (final n in melodyOf(cible)) n.$1] : [for (final n in cible.split(' ')) parseNote(n)],
    );

/// Variables des phrases : `mot` (ce qu'on demande, jamais la réponse en mode `lire`) et `rep` (la réponse en mots).
Map<String, String> pianoVars(String mode, String cible, {bool english = false}) {
  final task = pianoTask(mode, cible);
  final names = [for (final m in task.notes) noteName(m, english: english)].join(' ');
  return switch (mode) {
    'air' => {'mot': _airTitle(cible, english), 'rep': names},
    'lire' => {'mot': '', 'rep': names},
    _ => {'mot': names, 'rep': names},
  };
}

String _airTitle(String cible, bool english) {
  final [id, ...part] = cible.split(':');
  final title = english ? melodyTitles[id]!.$2 : melodyTitles[id]!.$1;
  if (part.isEmpty) return title;
  final which = part.first == '1' ? (english ? 'the beginning' : 'le début') : (english ? 'the end' : 'la fin');
  return english ? '$which of $title' : '$which de « $title »';
}
