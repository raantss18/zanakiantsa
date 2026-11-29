/// « Improviser » (ADR 0085) : l'app joue une boucle d'accompagnement, l'enfant invente sa mélodie avec les notes
/// conseillées. Quatre étapes, de la plus sûre à la plus libre (ordre usuel des initiations à l'improvisation,
/// **Supposé**) : les cinq notes de la gamme pentatonique (rien ne sonne faux), la gamme de do, les notes de l'accord en
/// cours, puis le blues.
library;

import 'dart:math';
import 'dart:typed_data';

import 'piano.dart';

class ImprovMode {
  const ImprovMode(
    this.id,
    this.fr,
    this.en,
    this.textFr,
    this.textEn,
    this.scale,
    this.progression, {
    this.followChord = false,
  });
  final String id, fr, en, textFr, textEn;

  /// Les notes conseillées (classes de hauteur, do = 0).
  final Set<int> scale;

  /// Un accord par mesure (4 temps), en noms de [improvChords].
  final List<String> progression;

  /// Conseiller seulement les notes de l'accord qui sonne (étape « notes de l'accord »).
  final bool followChord;
}

/// Accords de l'accompagnement : basse et accord, à la main gauche (autour de do3).
const improvChords = <String, (String, List<String>, String, String)>{
  'C': ('do2', ['do3', 'mi3', 'sol3'], 'Do', 'C'),
  'F': ('fa2', ['do3', 'fa3', 'la3'], 'Fa', 'F'),
  'G': ('sol2', ['si2', 'ré3', 'sol3'], 'Sol', 'G'),
  'Am': ('la2', ['do3', 'mi3', 'la3'], 'La mineur', 'A minor'),
  'C7': ('do2', ['mi3', 'sol3', 'sib3'], 'Do 7', 'C7'),
  'F7': ('fa2', ['mib3', 'fa3', 'la3'], 'Fa 7', 'F7'),
  'G7': ('sol2', ['ré3', 'fa3', 'si3'], 'Sol 7', 'G7'),
};

Set<int> chordClasses(String name) => {
  for (final n in improvChords[name]!.$2) parseNote(n) % 12,
};

const improvModes = [
  ImprovMode(
    'pentatonique',
    'Cinq notes magiques',
    'Five magic notes',
    'Do, ré, mi, sol, la : avec ces cinq notes, rien ne sonne faux. Invente !',
    'C, D, E, G, A: with these five notes nothing sounds wrong. Make something up!',
    {0, 2, 4, 7, 9},
    ['C', 'Am', 'F', 'G'],
  ),
  ImprovMode(
    'gamme',
    'La gamme de do',
    'The C scale',
    'Toutes les touches blanches. Essaie de finir tes phrases sur do.',
    'All the white keys. Try to end your phrases on C.',
    {0, 2, 4, 5, 7, 9, 11},
    ['C', 'F', 'G', 'C'],
  ),
  ImprovMode(
    'accord',
    'Les notes de l\'accord',
    'The chord notes',
    'Joue les notes en bleu : elles changent avec l\'accord. C\'est ce que font les musiciens.',
    'Play the blue notes: they change with the chord. That is what musicians do.',
    {0, 2, 4, 5, 7, 9, 11},
    ['C', 'F', 'G', 'C'],
    followChord: true,
  ),
  ImprovMode(
    'blues',
    'Le blues',
    'The blues',
    'Do, mi bémol, fa, fa dièse, sol, si bémol sur douze mesures de blues. Répète une petite idée, puis change-la.',
    'C, E flat, F, F sharp, G, B flat over twelve bars of blues. Repeat a small idea, then change it.',
    {0, 3, 5, 6, 7, 10},
    ['C7', 'C7', 'C7', 'C7', 'F7', 'F7', 'C7', 'C7', 'G7', 'F7', 'C7', 'G7'],
  ),
];

/// Notes conseillées à un moment : la gamme, ou seulement l'accord qui sonne.
Set<int> advised(ImprovMode m, int bar) => m.followChord
    ? chordClasses(m.progression[bar % m.progression.length])
    : m.scale;

/// Part des notes jouées qui étaient conseillées (pour un mot d'encouragement, jamais une note sur 20).
double inAdvice(ImprovMode m, List<(double, int)> played, double barSeconds) {
  if (played.isEmpty) return 0;
  var ok = 0;
  for (final (t, n) in played) {
    if (advised(m, (t / barSeconds).floor()).contains(n % 12)) ok++;
  }
  return ok / played.length;
}

/// La boucle d'accompagnement : à chaque mesure, la basse sur le 1er temps et l'accord sur les temps 1 et 3, doux.
/// [samples] : le son d'une note (le piano de l'app).
Float64List renderBacking(
  ImprovMode m,
  double bpm,
  int rate,
  Float64List Function(int midi) samples,
) {
  final beat = 60 / bpm;
  final bars = m.progression.length;
  final out = Float64List((bars * 4 * beat * rate).round());
  void add(int midi, double at, double gain) {
    final s = samples(midi);
    final from = (at * rate).round();
    for (var i = 0; i < s.length; i++) {
      // La fin d'une note qui dépasse la boucle revient au début : la boucle s'enchaîne sans trou.
      out[(from + i) % out.length] += s[i] * gain;
    }
  }

  for (var b = 0; b < bars; b++) {
    final (bass, chord, _, _) = improvChords[m.progression[b]]!;
    final t0 = b * 4 * beat;
    add(parseNote(bass), t0, 0.42);
    for (final at in [t0, t0 + 2 * beat]) {
      for (final n in chord) {
        add(parseNote(n), at, 0.22);
      }
    }
  }
  var peak = 1e-9;
  for (final v in out) {
    peak = max(peak, v.abs());
  }
  if (peak > 0.6) {
    for (var i = 0; i < out.length; i++) {
      out[i] *= 0.6 / peak;
    }
  }
  return out;
}
