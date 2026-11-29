import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/audio/piano_sound.dart';
import 'package:zanakiantsa/audio/pitch.dart';
import 'package:zanakiantsa/core/piano.dart';

/// Écoute du vrai piano (ADR 0083) : la hauteur est retrouvée sur le son de piano de l'app (partiels inharmoniques).
void main() {
  test('YIN retrouve la note de do3 à do6 sur un son de piano', () {
    for (var m = parseNote('do3'); m <= parseNote('do6'); m++) {
      final s = pianoSamples(m);
      // Un paquet de 1024 échantillons, pris après l'attaque, comme le micro.
      final hz = yinPitch(Float64List.sublistView(s, 1500, 2524), 22050);
      expect(hz, isNotNull, reason: noteName(m));
      expect(nearestNote(hz!).$1, m, reason: '${noteName(m)} : $hz Hz');
    }
  });

  test('pas de hauteur dans le bruit', () {
    final r = Random(1);
    final noise = Float64List.fromList([
      for (var i = 0; i < 1024; i++) r.nextDouble() * 0.2 - 0.1,
    ]);
    expect(yinPitch(noise, 22050), isNull);
  });

  test(
    'le détecteur donne la note une fois par attaque, et rien dans le silence',
    () {
      final d = NoteDetector();
      final silence = Float64List(1024);
      final out = <int>[];
      void feed(Float64List s) {
        for (var i = 0; i + 1024 <= s.length; i += 1024) {
          if (d.add(Float64List.sublistView(s, i, i + 1024)) case final n?) {
            out.add(n);
          }
        }
      }

      for (var i = 0; i < 5; i++) {
        feed(silence);
      }
      expect(out, isEmpty);
      feed(
        Float64List.fromList([...silence, ...pianoSamples(parseNote('mi4'))]),
      );
      feed(
        Float64List.fromList([
          ...silence,
          ...silence,
          ...pianoSamples(parseNote('sol4')),
        ]),
      );
      expect(out, [parseNote('mi4'), parseNote('sol4')]);
    },
  );

  test('note la plus proche et écart en cents', () {
    expect(nearestNote(440).$1, 69);
    expect(nearestNote(261.63).$1, 60);
    expect(nearestNote(452).$2, closeTo(46.6, 1));
  });

  // Cas vu sur la Pad 7 d'Antsa (2026-11-29) : le fa joué juste après le mi n'était pas reconnu.
  List<int> detect(Float64List s) {
    final d = NoteDetector();
    final out = <int>[];
    for (var i = 0; i + 1024 <= s.length; i += 1024) {
      if (d.add(Float64List.sublistView(s, i, i + 1024)) case final n?) out.add(n);
    }
    return out;
  }

  /// Notes enchaînées comme au piano : chacune commence avant que la précédente se soit tue (résonance mêlée un court
  /// instant), avec un bruit de pièce.
  Float64List legato(List<String> notes, {double gap = 0.45, double noise = 0.01, int seed = 1}) {
    final r = Random(seed);
    final step = (gap * 22050).round();
    final out = Float64List(step * notes.length + 30000 + 4096);
    // Comme au piano sans pédale : le doigt quitte la touche 80 ms après la note suivante, l'étouffoir arrête la corde
    // en 60 ms (la dernière note sonne jusqu'au bout).
    final hold = step + (0.08 * 22050).round(), damp = (0.06 * 22050).round();
    for (final (k, n) in notes.indexed) {
      final s = pianoSamples(parseNote(n));
      final last = k == notes.length - 1;
      for (var i = 0; i < s.length; i++) {
        final g = last || i < hold ? 1.0 : (i < hold + damp ? 1 - (i - hold) / damp : 0.0);
        if (g == 0) break;
        out[4096 + k * step + i] += s[i] * g;
      }
    }
    for (var i = 0; i < out.length; i++) {
      out[i] += (r.nextDouble() * 2 - 1) * noise;
    }
    return out;
  }

  test('mi puis fa liés : le fa est reconnu', () {
    expect(detect(legato(['mi4', 'fa4'])), [parseNote('mi4'), parseNote('fa4')]);
  });

  test('la position de do jouée liée, puis redescendue', () {
    final notes = ['do4', 'ré4', 'mi4', 'fa4', 'sol4', 'fa4', 'mi4', 'ré4', 'do4'];
    expect(detect(legato(notes)), [for (final n in notes) parseNote(n)]);
  });

  test('la même note jouée deux fois compte deux fois', () {
    expect(detect(legato(['fa4', 'fa4'], gap: 0.6)), [parseNote('fa4'), parseNote('fa4')]);
  });

  test('plus vite, et avec plus de bruit', () {
    final notes = ['do4', 'mi4', 'sol4', 'mi4', 'do4'];
    expect(detect(legato(notes, gap: 0.3, noise: 0.03, seed: 7)), [for (final n in notes) parseNote(n)]);
  });

  test('main gauche : do3 à sol3 liés', () {
    final notes = ['do3', 'ré3', 'mi3', 'fa3', 'sol3'];
    expect(detect(legato(notes)), [for (final n in notes) parseNote(n)]);
  });

  // Note attendue (2026-11-29, Pad 7 d'Antsa, piano d'un téléphone) : vérifier la note demandée plutôt que deviner.
  List<int> detectWanting(Float64List s, int? Function() want) {
    final d = NoteDetector(expected: want);
    final out = <int>[];
    for (var i = 0; i + 1024 <= s.length; i += 1024) {
      if (d.add(Float64List.sublistView(s, i, i + 1024)) case final n?) out.add(n);
    }
    return out;
  }

  /// Un son de haut-parleur de téléphone : sans graves (fondamentale affaiblie), un peu saturé.
  Float64List phone(String note, {int seed = 3}) {
    final r = Random(seed);
    final f = frequency(parseNote(note));
    final out = Float64List(4096 + 22050);
    for (var i = 0; i < 22050; i++) {
      final t = i / 22050;
      final env = exp(-3 * t) * min(1.0, t / 0.004);
      final v = 0.15 * sin(2 * pi * f * t) + 0.5 * sin(4 * pi * f * t) + 0.3 * sin(6 * pi * f * t) + 0.15 * sin(8 * pi * f * t);
      out[4096 + i] = (v * env * 1.6).clamp(-0.6, 0.6) * 0.1 + (r.nextDouble() * 2 - 1) * 0.004;
    }
    return out;
  }

  test('la note attendue est reconnue même par un haut-parleur de téléphone (fondamentale faible)', () {
    for (final n in ['do4', 'ré4', 'mi4', 'fa4', 'sol4']) {
      expect(detectWanting(phone(n), () => parseNote(n)), [parseNote(n)], reason: n);
    }
  });

  test('une autre note jouée n\'est pas prise pour la note attendue', () {
    // On attend do : sol, mi, fa et ré joués ne doivent pas donner do.
    for (final n in ['sol4', 'mi4', 'fa4', 'ré4']) {
      expect(detectWanting(legato([n]), () => parseNote('do4')), isNot(contains(parseNote('do4'))), reason: n);
    }
    // On attend fa : mi joué n'est pas fa.
    expect(detectWanting(legato(['mi4']), () => parseNote('fa4')), [parseNote('mi4')]);
  });

  test('do-ré-mi-fa-sol liés, chaque note attendue à son tour', () {
    final notes = ['do4', 'ré4', 'mi4', 'fa4', 'sol4'];
    var k = 0;
    final out = <int>[];
    final d = NoteDetector(expected: () => k < notes.length ? parseNote(notes[k]) : null);
    final s = legato(notes);
    for (var i = 0; i + 1024 <= s.length; i += 1024) {
      if (d.add(Float64List.sublistView(s, i, i + 1024)) case final n?) {
        out.add(n);
        if (k < notes.length && n == parseNote(notes[k])) k++;
      }
    }
    expect(out, [for (final n in notes) parseNote(n)]);
  });

  test('un piano de téléphone très faible, loin de la tablette, est encore reconnu', () {
    for (final n in ['do4', 'ré4', 'mi4', 'fa4', 'sol4']) {
      final quiet = Float64List.fromList([for (final v in phone(n)) v * 0.35]);
      expect(detectWanting(quiet, () => parseNote(n)), [parseNote(n)], reason: n);
    }
  });
}
