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

/// Nom d'une note (sans l'octave), en français ou en anglais. [flat] : une touche noire écrite en bémol (si♭ plutôt que
/// la♯, ADR 0093).
String noteName(int midi, {bool english = false, bool flat = false}) =>
    flat && isBlack(midi)
        ? '${(english ? noteNamesEn : noteNamesFr)[(midi + 1) % 12]}♭'
        : (english ? noteNamesEn : noteNamesFr)[midi % 12];

/// Écrite avec un bémol dans le contenu (« sib4 », « si♭4 ») ?
bool writtenFlat(String note) => RegExp(r'^(do|ré|re|mi|fa|sol|la|si)[b♭]').hasMatch(note.trim());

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
/// Un air peut être joué dans une autre position : « clair-de-la-lune@sol4 » commence sur sol4 au lieu de do4 (position
/// de sol), « …@do3 » à la main gauche, une octave plus bas.
List<MelodyNote> melodyOf(String cible) {
  final [head, ...at] = cible.split('@');
  final shift = at.isEmpty ? 0 : parseNote(at.first) - 60;
  final [id, ...part] = head.split(':');
  final all = melodies[id]!;
  final notes = part.isEmpty ? all : all.sublist(melodyPhrases[id]![int.parse(part.first) - 1].$1, melodyPhrases[id]![int.parse(part.first) - 1].$2);
  return [for (final (m, d) in notes) (m + shift, d)];
}

/// Place d'une note sur la portée en clé de fa, comme [trebleStep] : sol2 sur la ligne du bas (0), do3 = 3, la3 = 8
/// (ligne du haut), do4 = 10 (ligne supplémentaire au-dessus).
int bassStep(int midi) => trebleStep(midi) + 12;

/// Titres des airs.
const melodyTitles = {
  'clair-de-la-lune': ('Au clair de la lune', 'Au clair de la lune'),
  'frere-jacques': ('Frère Jacques', 'Are You Sleeping, Brother John?'),
};

/// Ce que l'enfant doit jouer pour une question, selon le mode de la compétence :
/// - `trouver` : une note, à n'importe quelle octave (on compare le nom) ;
/// - `suite` : une suite de notes, dans l'ordre ;
/// - `lire` : une note montrée sur la portée, à la bonne hauteur ;
/// - `air` : un air entier, dans l'ordre ;
/// - `accord` : une suite de « moments » de plusieurs notes ensemble (accord d'une main, ou une note par main sur deux
///   portées, ADR 0091) ; à l'écran, les notes d'un moment se jouent ensemble ou l'une après l'autre, dans n'importe
///   quel ordre.
class PianoTask {
  PianoTask(this.mode, this.notes, [List<double>? beats, List<int>? groups, this.fingers, this.flats = const {}, this.rests = const {}, this.meter, this.bars = const {}, this.measureRests = const {}, this.ties = const {}, this.staccato = const {}, this.nuance, this.slurs = const {}])
      : beats = beats ?? [for (final _ in notes) 1.0],
        groups = groups ?? [for (var i = 0; i < notes.length; i++) i];
  final String mode;
  final List<int> notes;

  /// Le doigt de chaque note (1 = pouce … 5 = petit doigt), écrit au-dessus de la portée ; null : pas de doigté
  /// (ADR 0092, gammes et passage du pouce).
  final List<int?>? fingers;

  /// Les touches noires écrites en bémol (hauteurs MIDI) : sur la portée, à la place de la note d'au-dessus, avec ♭
  /// (ADR 0093).
  final Set<int> flats;

  /// Les silences (ADR 0097) : la durée en temps du silence écrit après la note [i] (mode `rythme`).
  final Map<int, double> rests;

  /// La mesure (ADR 0098) : le nombre de temps de chaque mesure (2, 3 ou 4, chiffrage 2/4, 3/4, 4/4) ; null : pas de
  /// mesure écrite.
  final int? meter;

  /// Les barres de mesure (ADR 0098) : une barre après la note [i] (et le silence qui la suit).
  final Set<int> bars;

  /// La pause d'une mesure entière (ADR 0111) : après la note [i] et sa barre, une mesure de silence (le chiffrage en
  /// temps), puis une autre barre. Écrite « | s4 | » : la pause vaut toute la mesure, même en 3/4.
  final Map<int, double> measureRests;

  /// Les liaisons de prolongation (ADR 0115) : la note [i] est liée à la suivante, de même hauteur ; la suivante n'est pas
  /// rejouée, sa durée s'ajoute. https://fr.wikipedia.org/wiki/Liaison_de_prolongation
  final Set<int> ties;

  /// Les notes piquées (ADR 0117) : un point au-dessus ou au-dessous de la tête, du côté opposé à la hampe ; on la joue
  /// courte, détachée de la suivante. https://fr.wikipedia.org/wiki/Staccato
  final Set<int> staccato;

  /// Les liaisons d'expression (ADR 0118) : la note [i] est liée à la suivante, de hauteur différente ; on les joue legato,
  /// sans silence entre elles. https://en.wikipedia.org/wiki/Slur_(music)
  final Set<int> slurs;

  /// La nuance de la phrase (ADR 0116) : « p » piano (doux), « f » forte (fort), « < » crescendo, « > » decrescendo.
  /// https://fr.wikipedia.org/wiki/Nuance_(musique)
  final String? nuance;

  /// Le volume de la note [i] (1 = fort) selon la nuance : p doux, f fort, crescendo de doux à fort, decrescendo l'inverse.
  double gainOf(int i) {
    final n = notes.length, at = n < 2 ? 1.0 : i / (n - 1);
    return switch (nuance) {
      'p' => nuanceSoft,
      '<' => nuanceSoft * pow(1 / nuanceSoft, at),
      '>' => nuanceSoft * pow(1 / nuanceSoft, 1 - at),
      _ => 1.0,
    }.toDouble();
  }

  /// Les écarts entre frappes d'un rythme (ADR 0115) : une note liée à la suivante tient jusqu'à la fin de celle-ci.
  List<double> get tapGaps {
    final out = <double>[];
    for (var i = 0; i < beats.length; i++) {
      ties.contains(i - 1) ? out.last += gapAfter(i) : out.add(gapAfter(i));
    }
    return out;
  }

  /// Le temps entre la note [i] et la suivante : sa durée, plus les silences qui la suivent.
  double gapAfter(int i) => beats[i] + (rests[i] ?? 0) + (measureRests[i] ?? 0);

  /// Le nom d'une note de la tâche, en bémol si elle est écrite ainsi.
  String nameOf(int midi, {bool english = false}) => noteName(midi, english: english, flat: flats.contains(midi));

  /// Durée de chaque note en temps (air et rythme).
  final List<double> beats;

  /// Le moment de chaque note (croissant) : deux notes du même moment se jouent ensemble. Ailleurs qu'en mode
  /// `accord`, une note par moment.
  final List<int> groups;

  /// Nombre de moments à jouer.
  int get steps => groups.isEmpty ? 0 : groups.last + 1;

  /// Les notes du moment [g], de la plus grave à la plus aiguë.
  List<int> stepNotes(int g) =>
      [for (final (i, m) in notes.indexed) if (groups[i] == g) m]..sort();

  /// Deux portées (clé de sol et clé de fa) : la main gauche (sol3 ou plus grave) et la main droite (do4 ou plus haut)
  /// jouent. Un si3 seul sous un accord de main droite reste en clé de sol, sur une ligne supplémentaire.
  bool get grandStaff => notes.reduce(min) <= 55 && notes.reduce(max) >= 60;

  /// Une touche jouée est-elle la bonne pour la note [i] ?
  bool accepts(int i, int midi) =>
      mode == 'trouver' ? midi % 12 == notes[i] % 12 : midi == notes[i];
}

/// La tâche d'une cible du contenu (`parametres.cibles`) : des notes séparées par des espaces (« do4 ré4 mi4 »), ou
/// l'identifiant d'un air (mode `air`). Mode `suite` : un doigt facultatif après chaque note (« do4/1 »).
/// Mode `rythme` : des durées en temps (« 1 1 2 » = noire, noire, blanche), frappées sur n'importe quelle touche.
/// Mode `accord` : des moments séparés par des espaces, les notes d'un moment liées par « + », une durée en temps
/// après « : » si ce n'est pas une noire (« do3+do4 mi4:2 »).
PianoTask pianoTask(String mode, String cible) => switch (mode) {
      'air' => PianoTask(mode, [for (final n in melodyOf(cible)) n.$1], [for (final n in melodyOf(cible)) n.$2]),
      'rythme' => _rhythmTask(cible),
      'accord' => _chordTask(cible),
      'nuance' => _nuanceTask(cible),
      _ => _noteTask(mode, cible),
    };

/// Un rythme : des durées en temps ; « s0.5 » (demi-soupir), « s1 » (soupir), « s2 » (demi-pause) ou « s4 » (pause) :
/// un silence après la note d'avant (ADR 0097, 0108).
/// Mesures (ADR 0098) : un chiffrage facultatif en tête (« 3/4 ») et « | » pour chaque barre de mesure.
/// « | s4 | » : la pause d'une mesure entière (ADR 0111), qui dure tout le chiffrage. « t » : un triolet de croches,
/// trois notes dans un temps (ADR 0114). « 2~ » : la note liée à la suivante, qu'on ne refrappe pas (ADR 0115).
PianoTask _rhythmTask(String cible) {
  final beats = <double>[], rests = <int, double>{}, bars = <int>{}, measureRests = <int, double>{}, ties = <int>{};
  int? meter;
  String? prev;
  for (final d in cible.split(' ')) {
    final before = prev;
    prev = d;
    if (d.contains('/')) {
      meter = int.parse(d.split('/').first);
    } else if (d == '|') {
      if (beats.isEmpty) throw FormatException('une barre avant la première note : « $cible »');
      // La barre qui ferme une mesure de silence est déjà comptée avec elle.
      if (before != 's4' || !measureRests.containsKey(beats.length - 1)) bars.add(beats.length - 1);
    } else if (d == 's4' && before == '|') {
      if (meter == null) throw FormatException('une pause de mesure sans chiffrage : « $cible »');
      measureRests[beats.length - 1] = meter.toDouble();
    } else if (d == 't') {
      beats.addAll(const [tripletBeat, tripletBeat, tripletBeat]); // un triolet de croches (ADR 0114)
    } else if (d.startsWith('s')) {
      if (beats.isEmpty) throw FormatException('un silence avant la première note : « $cible »');
      rests[beats.length - 1] = (rests[beats.length - 1] ?? 0) + double.parse(d.substring(1));
    } else if (d.endsWith('~')) {
      ties.add(beats.length); // liée à la note suivante (ADR 0115)
      beats.add(double.parse(d.substring(0, d.length - 1)));
    } else {
      beats.add(double.parse(d));
    }
  }
  return PianoTask('rythme', [for (final _ in beats) 60], beats, null, null, const {}, rests, meter, bars, measureRests,
      ties);
}

/// Les mesures d'un rythme (ADR 0098) : la durée de chacune, silences compris (« 4/4 2 1 1 | 4 » → [4, 4]).
List<double> rhythmBars(String cible) {
  final out = <double>[0];
  int? meter;
  String? prev;
  for (final d in cible.split(' ')) {
    if (d.contains('/')) {
      meter = int.parse(d.split('/').first);
    } else if (d == '|') {
      out.add(0);
    } else if (d == 's4' && prev == '|' && meter != null) {
      out.last += meter; // la pause d'une mesure entière (ADR 0111)
    } else {
      out.last += d == 't' ? 1 : double.parse(d.startsWith('s') ? d.substring(1) : d.replaceAll('~', ''));
    }
    prev = d;
  }
  return out;
}

/// Les figures d'un rythme, dans l'ordre, silences compris (« noire, soupir, blanche »).
List<String> rhythmWords(String cible, {bool english = false}) => [
      for (final d in cible.split(' '))
        if (d != '|' && !d.contains('/'))
          d == 't'
              ? (english ? 'triplet' : 'triolet')
              : d.startsWith('s')
              ? (english ? restNames[double.parse(d.substring(1))]!.$2 : restNames[double.parse(d.substring(1))]!.$1)
              : d.endsWith('~')
              ? (english
                  ? '${rhythmNames[double.parse(d.substring(0, d.length - 1))]!.$2} tied'
                  : '${rhythmNames[double.parse(d.substring(0, d.length - 1))]!.$1} liée')
              : (english ? rhythmNames[double.parse(d)]!.$2 : rhythmNames[double.parse(d)]!.$1),
    ];

/// Noms des silences (durée en temps) : https://fr.wikipedia.org/wiki/Silence_en_musique (ADR 0097).
final restNames = <double, (String, String)>{
  0.5: ('demi-soupir', 'eighth rest'),
  1.0: ('soupir', 'quarter rest'),
  2.0: ('demi-pause', 'half rest'),
  4.0: ('pause', 'whole rest'),
};

/// Le volume d'une note jouée piano (ADR 0116) : un quart du forte, environ 12 dB plus bas (**Supposé**, réglé à
/// l'oreille : la différence doit s'entendre sur le haut-parleur d'une tablette).
const nuanceSoft = 0.25;

/// Les nuances (ADR 0116) : le signe, son nom et ce qu'il veut dire.
const nuanceNames = {
  'p': ('piano', 'doux', 'piano', 'soft'),
  'f': ('forte', 'fort', 'forte', 'loud'),
  '<': ('crescendo', 'de plus en plus fort', 'crescendo', 'louder and louder'),
  '>': ('decrescendo', 'de plus en plus doux', 'decrescendo', 'softer and softer'),
};

/// Les réponses proposées pour une nuance : p et f, ou crescendo et decrescendo.
List<String> nuanceChoices(String nuance) => nuance == 'p' || nuance == 'f' ? const ['p', 'f'] : const ['<', '>'];

/// Une nuance à reconnaître à l'oreille (ADR 0116) : le signe, puis la phrase jouée (do4 ré4 mi4 fa4 sol4 par défaut).
PianoTask _nuanceTask(String cible) {
  final [sign, ...rest] = cible.split(' ');
  if (!nuanceNames.containsKey(sign)) throw FormatException('nuance inconnue : « $cible »');
  final notes = [for (final n in rest.isEmpty ? const ['do4', 'ré4', 'mi4', 'fa4', 'sol4'] : rest) parseNote(n)];
  return PianoTask('nuance', notes, null, null, null, const {}, const {}, null, const {}, const {}, const {}, const {}, sign);
}

/// Staccato (ADR 0117) : une note piquée se relâche avant ce temps ; une note tenue se garde au moins [heldMs].
/// Legato (ADR 0118) : entre deux notes liées, au plus [legatoGapMs] de silence (« une très légère interruption »,
/// en.wikipedia.org/wiki/Legato ; la valeur est **Supposée**).
const staccatoMs = 250, heldMs = 400, legatoGapMs = 80;

/// Ce que dit le juge du toucher (ADR 0117, 0118).
enum Touch {
  /// Rien à dire pour l'instant (la note attend d'être relâchée).
  wait,

  /// Une note de plus est jouée juste ([ArticulationJudge.done] a avancé).
  next,

  /// Pas la bonne touche.
  wrongNote,

  /// Note piquée tenue trop longtemps.
  tooLong,

  /// Note sans point relâchée trop tôt.
  tooShort,

  /// Un silence entre deux notes liées.
  gap,
}

/// Le juge du toucher (staccato et legato) : la note piquée se relâche vite, la note sans point se tient, et sous une
/// liaison la note suivante s'enfonce avant que la précédente se relâche (ou presque aussitôt après). Les temps sont en
/// millisecondes ; rien ne dépend de l'écran, pour pouvoir le tester.
class ArticulationJudge {
  ArticulationJudge(this.task);
  final PianoTask task;

  /// Les notes jouées justes.
  int done = 0;

  /// La touche enfoncée de la note [done], et quand.
  (int, int)? _down;

  /// Une note liée relâchée avant la suivante : quand (la suivante doit venir dans [legatoGapMs]).
  int? _liftAt;

  Touch press(int m, int now) {
    final n = task.notes.length;
    // Sous la liaison : la suivante pendant que la précédente est tenue, c'est le legato.
    if (_down != null && task.slurs.contains(done) && done + 1 < n && task.accepts(done + 1, m)) {
      done++;
      _down = (m, now);
      return Touch.next;
    }
    if (done < n && task.accepts(done, m)) {
      final lift = _liftAt;
      _liftAt = null;
      if (lift != null && now - lift > legatoGapMs) {
        // Un silence sous la liaison : on reprend à la note d'avant.
        done--;
        _down = null;
        return Touch.gap;
      }
      _down = (m, now);
      return Touch.wait;
    }
    return Touch.wrongNote;
  }

  Touch release(int m, int now) {
    final d = _down;
    if (d == null || d.$1 != m) return Touch.wait;
    _down = null;
    final held = now - d.$2;
    if (task.slurs.contains(done)) {
      // Relâchée avant la suivante : la note compte, la suivante doit venir tout de suite.
      _liftAt = now;
      done++;
      return Touch.next;
    }
    if (task.staccato.contains(done)) {
      if (held >= staccatoMs) return Touch.tooLong;
    } else if (held < heldMs && !task.slurs.contains(done - 1)) {
      return Touch.tooShort;
    }
    done++;
    return Touch.next;
  }

  /// On recommence (trois erreurs) : tout est oublié.
  void reset() {
    done = 0;
    _down = null;
    _liftAt = null;
  }
}

/// Des notes séparées par des espaces, chacune avec son doigt facultatif après « / » (« do4/1 ré4/2 fa4/1 »).
PianoTask _noteTask(String mode, String cible) {
  final notes = <int>[], fingers = <int?>[], flats = <int>{}, staccato = <int>{}, slurs = <int>{};
  int? slurFrom;
  for (var n in cible.split(' ')) {
    // « (do4 ré4 mi4) » : une liaison d'expression, legato (ADR 0118).
    if (n.startsWith('(')) {
      slurFrom = notes.length;
      n = n.substring(1);
    }
    var slurEnd = false;
    if (n.endsWith(')')) {
      slurEnd = true;
      n = n.substring(0, n.length - 1);
    }
    // « mi4. » : une note piquée (ADR 0117).
    if (n.endsWith('.')) {
      staccato.add(notes.length);
      n = n.substring(0, n.length - 1);
    }
    final [name, ...f] = n.split('/');
    notes.add(parseNote(name));
    if (writtenFlat(name)) flats.add(notes.last);
    fingers.add(f.isEmpty ? null : int.parse(f.first));
    if (slurEnd) {
      if (slurFrom == null || slurFrom == notes.length - 1) throw FormatException('liaison sans deux notes : « $cible »');
      for (var i = slurFrom; i < notes.length - 1; i++) {
        slurs.add(i);
      }
      slurFrom = null;
    }
  }
  if (slurFrom != null) throw FormatException('liaison non fermée : « $cible »');
  return PianoTask(mode, notes, null, null, fingers.every((f) => f == null) ? null : fingers, flats, const {}, null,
      const {}, const {}, const {}, staccato, null, slurs);
}

PianoTask _chordTask(String cible) {
  final notes = <int>[], beats = <double>[], groups = <int>[], flats = <int>{};
  for (final (g, step) in cible.split(' ').indexed) {
    final [head, ...dur] = step.split(':');
    final b = dur.isEmpty ? 1.0 : double.parse(dur.first);
    final ms = [for (final n in head.split('+')) parseNote(n)]..sort();
    flats.addAll([for (final n in head.split('+')) if (writtenFlat(n)) parseNote(n)]);
    if (ms.toSet().length != ms.length) throw FormatException('note en double dans « $step »');
    for (final m in ms) {
      notes.add(m);
      beats.add(b);
      groups.add(g);
    }
  }
  return PianoTask('accord', notes, beats, groups, null, flats);
}

/// La croche de triolet (ADR 0114) : trois croches dans le temps d'une noire, écrites « t » dans une cible de rythme.
/// https://fr.wikipedia.org/wiki/Triolet_(musique) : « trois en l'espace de deux », signalé par un « 3 ».
const tripletBeat = 1 / 3;

/// Ce qu'on écrit sous chaque note d'un rythme : le nom de la figure, ou une syllabe pour les croches de triolet,
/// « tri-o-let » (« trip-a-let » en anglais : syllabes de comptage, choix de l'app, **Supposé**).
List<String> rhythmLabels(List<double> beats, {bool english = false}) {
  final out = <String>[];
  var k = 0;
  for (final b in beats) {
    if (b == tripletBeat) {
      out.add((english ? const ['trip', 'a', 'let'] : const ['tri', 'o', 'let'])[k % 3]);
      k++;
    } else {
      k = 0;
      out.add(english ? rhythmNames[b]!.$2 : rhythmNames[b]!.$1);
    }
  }
  return out;
}

/// Le « 3 » au-dessus de la note du milieu de chaque triolet (ADR 0114), null ailleurs.
List<String?> tripletMarks(List<double> beats) {
  final out = <String?>[];
  var k = 0;
  for (final b in beats) {
    final t = b == tripletBeat;
    out.add(t && k % 3 == 1 ? '3' : null);
    k = t ? k + 1 : 0;
  }
  return out;
}

/// Noms des figures de note (durée en temps).
final rhythmNames = <double, (String, String)>{
  tripletBeat: ('croche de triolet', 'triplet eighth note'),
  0.5: ('croche', 'eighth note'),
  1.0: ('noire', 'quarter note'),
  1.5: ('noire pointée', 'dotted quarter note'),
  2.0: ('blanche', 'half note'),
  3.0: ('blanche pointée', 'dotted half note'),
  4.0: ('ronde', 'whole note'),
};

/// Rythme frappé juste ? [taps] : instants des frappes (en millisecondes) ; on compare chaque écart à la durée attendue,
/// le tempo étant celui de l'enfant (pas de métronome imposé). La dernière note n'a pas d'écart mesurable. Tolérance
/// ±35 % (choix de l'app, **Supposé** : à mesurer avec des enfants).
bool rhythmOk(List<double> beats, List<int> taps, {double tolerance = 0.35}) {
  if (taps.length != beats.length || taps.length < 2) return false;
  final gaps = [for (var i = 0; i + 1 < taps.length; i++) (taps[i + 1] - taps[i]).toDouble()];
  final expected = beats.sublist(0, gaps.length);
  // Le tempo de l'enfant : la médiane des durées d'un temps (une moyenne laissait passer une blanche jouée comme une noire).
  final perBeat = [for (var i = 0; i < gaps.length; i++) gaps[i] / expected[i]]..sort();
  final beat = perBeat[perBeat.length ~/ 2];
  if (beat < 120 || beat > 2000) return false;
  for (var i = 0; i < gaps.length; i++) {
    if ((gaps[i] / (expected[i] * beat) - 1).abs() > tolerance) return false;
  }
  return true;
}

/// Variables des phrases : `mot` (ce qu'on demande, jamais la réponse en mode `lire`) et `rep` (la réponse en mots).
Map<String, String> pianoVars(String mode, String cible, {bool english = false}) {
  final task = pianoTask(mode, cible);
  final names = [for (final m in task.notes) task.nameOf(m, english: english)].join(' ');
  return switch (mode) {
    'air' => {'mot': _airTitle(cible, english), 'rep': names},
    // Lire et l'oreille : la question ne donne jamais les notes, ce sont elles qu'on cherche.
    'lire' || 'oreille' => {'mot': '', 'rep': names},
    // La nuance s'entend : la question ne la dit pas ; la réponse donne le nom et le sens (« piano, doux »).
    'nuance' => {
        'mot': '',
        'rep': () {
          final n = nuanceNames[task.nuance]!;
          return english ? '${n.$3}, ${n.$4}' : '${n.$1}, ${n.$2}';
        }(),
      },
    // Staccato (ADR 0117) : chaque note piquée le dit (« do piqué, ré, mi piqué »).
    'staccato' || 'legato' => () {
        // Une liaison (ADR 0118) : ses notes ensemble, puis « liés » (« do, ré, mi liés, sol piqué »).
        final out = <String>[];
        var run = <String>[];
        for (final (i, m) in task.notes.indexed) {
          final name = task.staccato.contains(i)
              ? (english ? '${task.nameOf(m, english: true)} staccato' : '${task.nameOf(m)} piqué')
              : task.nameOf(m, english: english);
          if (task.slurs.contains(i) || task.slurs.contains(i - 1)) {
            run.add(name);
            if (!task.slurs.contains(i)) {
              out.add('${run.join(', ')} ${english ? 'slurred' : 'liés'}');
              run = [];
            }
          } else {
            out.add(name);
          }
        }
        final s = out.join(', ');
        return {'mot': s, 'rep': s};
      }(),
    // Plusieurs notes lues : séparées par des virgules, la voix marque la pause (« do, mi, sol »).
    'lecture' => {'mot': '', 'rep': [for (final m in task.notes) task.nameOf(m, english: english)].join(', ')},
    'rythme' => {
        'mot': rhythmWords(cible, english: english).join(', '),
        'rep': rhythmWords(cible, english: english).join(', '),
      },
    'accord' => () {
        final s = [
          for (var g = 0; g < task.steps; g++) [for (final m in task.stepNotes(g)) task.nameOf(m, english: english)].join('-'),
        ].join(', ');
        return {'mot': s, 'rep': s};
      }(),
    _ => {'mot': names, 'rep': names},
  };
}

String _airTitle(String cible, bool english) {
  final [id, ...part] = cible.split('@').first.split(':');
  final title = english ? melodyTitles[id]!.$2 : melodyTitles[id]!.$1;
  if (part.isEmpty) return title;
  final which = part.first == '1' ? (english ? 'the beginning' : 'le début') : (english ? 'the end' : 'la fin');
  return english ? '$which of $title' : '$which de « $title »';
}

/// Lecture chronométrée (ADR 0110) : le temps d'une suite lue, au dixième de seconde (« 7,4 s », « 7.4 s » en anglais).
String chronoText(int ms, {bool english = false}) {
  final s = (ms / 100).round() / 10;
  final txt = s.toStringAsFixed(1);
  return '${english ? txt : txt.replaceAll('.', ',')} s';
}

/// Le record d'une leçon chronométrée : seulement un temps sans aide (ni correction ni démonstration), et plus court.
/// Jamais de temps « raté » : le chrono ne fait que comparer l'enfant à lui-même.
({int? best, bool beaten}) chronoRecord(int ms, int? best, {required bool helped}) {
  if (helped) return (best: best, beaten: false);
  if (best == null || ms < best) return (best: ms, beaten: true);
  return (best: best, beaten: false);
}
