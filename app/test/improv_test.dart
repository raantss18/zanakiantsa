import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/core/improv.dart';
import 'package:zanakiantsa/core/piano.dart';

/// « Improviser » (ADR 0085).
void main() {
  test(
    'chaque accord de chaque boucle est connu, et sa basse est sous l\'accord',
    () {
      for (final m in improvModes) {
        for (final name in m.progression) {
          final (bass, chord, _, _) = improvChords[name]!;
          for (final n in chord) {
            expect(
              parseNote(bass),
              lessThan(parseNote(n)),
              reason: '$name : $bass sous $n',
            );
          }
        }
      }
    },
  );

  test('pentatonique : les notes conseillées vont avec tous les accords de la boucle (rien ne sonne faux)', () {
    final m = improvModes.firstWhere((x) => x.id == 'pentatonique');
    expect(m.scale, {0, 2, 4, 7, 9});
    // Chaque accord partage au moins deux notes avec la gamme : la mélodie a toujours de quoi se poser.
    for (final name in m.progression) {
      expect(
        chordClasses(name).intersection(m.scale).length,
        greaterThanOrEqualTo(2),
        reason: name,
      );
    }
  });

  test('notes de l\'accord : le conseil suit l\'accord de la mesure', () {
    final m = improvModes.firstWhere((x) => x.followChord);
    expect(advised(m, 0), chordClasses('C'));
    expect(advised(m, 1), chordClasses('F'));
    expect(advised(m, 5), chordClasses('F'));
  });

  test('part des notes conseillées jouées', () {
    final m = improvModes.first;
    expect(inAdvice(m, const [], 2), 0);
    expect(
      inAdvice(m, const [(0.1, 60), (0.5, 62), (1.0, 61), (1.5, 67)], 2),
      0.75,
    );
  });

  test('la boucle : la bonne durée, jamais saturée', () {
    for (final m in improvModes) {
      final out = renderBacking(
        m,
        84,
        8000,
        (midi) => Float64List.fromList(List.filled(4000, 0.5)),
      );
      expect(
        out.length,
        (m.progression.length * 4 * 60 / 84 * 8000).round(),
        reason: m.id,
      );
      expect(out.every((v) => v.abs() <= 0.6 + 1e-9), isTrue, reason: m.id);
    }
  });
}
