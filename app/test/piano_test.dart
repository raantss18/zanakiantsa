import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/activities/piano.dart';
import 'package:zanakiantsa/audio/piano_sound.dart';
import 'package:zanakiantsa/core/piano.dart';

/// Le piano (ADR 0082).
void main() {
  test('noms et hauteurs des notes', () {
    expect(parseNote('do4'), 60);
    expect(parseNote('la4'), 69);
    expect(parseNote('ré4'), 62);
    expect(parseNote('fa#3'), 54);
    expect(parseNote('sib4'), 70);
    expect(noteName(60), 'do');
    expect(noteName(67, english: true), 'G');
    expect(frequency(69), closeTo(440, 1e-9));
    expect(isBlack(61), isTrue);
    expect(isBlack(64), isFalse);
  });

  test('place sur la portée en clé de sol : do4 sous la portée, mi4 ligne du bas, sol4 2e ligne', () {
    expect(trebleStep(parseNote('do4')), -2);
    expect(trebleStep(parseNote('mi4')), 0);
    expect(trebleStep(parseNote('sol4')), 2);
    expect(trebleStep(parseNote('fa5')), 8); // ligne du haut
    expect(trebleStep(parseNote('do5')), 5);
  });

  test('les airs restent en position de do (do4 à sol4), cinq doigts', () {
    for (final e in melodies.entries) {
      for (final (m, beats) in e.value) {
        expect(
          m,
          inInclusiveRange(parseNote('do4'), parseNote('sol4')),
          reason: e.key,
        );
        expect(beats, greaterThan(0));
      }
      expect(melodyTitles.containsKey(e.key), isTrue);
    }
  });

  test('trouver accepte la note à toute octave ; lire et les suites demandent la hauteur exacte', () {
    final find = pianoTask('trouver', 'do4');
    expect(find.accepts(0, 72), isTrue);
    expect(find.accepts(0, 62), isFalse);
    final read = pianoTask('lire', 'do4');
    expect(read.accepts(0, 72), isFalse);
    expect(read.accepts(0, 60), isTrue);
    expect(
      pianoTask('air', 'clair-de-la-lune').notes.length,
      melodies['clair-de-la-lune']!.length,
    );
  });

  test('en mode lire, la question ne donne jamais le nom de la note', () {
    expect(pianoVars('lire', 'sol4')['mot'], isEmpty);
    expect(pianoVars('lire', 'sol4')['rep'], 'sol');
    expect(pianoVars('suite', 'do4 ré4')['mot'], 'do ré');
  });

  test('le son d\'une touche : WAV mono, sans saturation', () {
    final s = pianoSamples(60);
    expect(s.length, greaterThan(20000));
    expect(s.every((x) => x.abs() <= 1), isTrue);
    expect(pianoWav(60).sublist(0, 4), 'RIFF'.codeUnits);
  });

  testWidgets(
    'le clavier : une touche par note, au toucher la bonne note part',
    (t) async {
      final h = t.ensureSemantics();
    final played = <int>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: PianoKeyboard(low: 60, high: 72, onKey: played.add),
            ),
          ),
        ),
      );
      // 8 blanches (do4 à do5) et 5 noires.
      expect(find.bySemanticsLabel('do'), findsNWidgets(2));
      expect(find.bySemanticsLabel('do♯'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('mi'));
      await t.tap(find.bySemanticsLabel('fa♯'));
      expect(played, [64, 66]);
    h.dispose();
    },
  );

  testWidgets('la portée se dessine pour chaque note de la position de do', (
    t,
  ) async {
    for (final n in ['do4', 'ré4', 'mi4', 'fa4', 'sol4', 'do5']) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 360,
              height: 190,
              child: CustomPaint(painter: StaffPainter(parseNote(n))),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull, reason: n);
    }
  });
}
