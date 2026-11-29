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
          if (d.add(Float64List.sublistView(s, i, i + 1024)) case final n?)
            out.add(n);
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
}
