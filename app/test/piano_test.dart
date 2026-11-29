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

  test('clé de fa : sol2 ligne du bas, fa3 4e ligne, do4 au-dessus', () {
    expect(bassStep(parseNote('sol2')), 0);
    expect(bassStep(parseNote('fa3')), 6);
    expect(bassStep(parseNote('la3')), 8);
    expect(bassStep(parseNote('do4')), 10);
  });

  test('un air transposé garde ses intervalles et reste dans cinq doigts', () {
    final sol = melodyOf('frere-jacques@sol4');
    expect(sol.first.$1, parseNote('sol4'));
    expect(sol.map((n) => n.$1).reduce((a, b) => a > b ? a : b), parseNote('ré5'));
    expect(melodyOf('clair-de-la-lune:2@do3').first.$1, parseNote('do3'));
    expect(pianoVars('air', 'clair-de-la-lune:1@do3')['mot'], 'le début de « Au clair de la lune »');
  });

  test('rythme : juste à toute vitesse, faux si une blanche est jouée comme une noire', () {
    const beats = [1.0, 1.0, 2.0, 1.0];
    expect(rhythmOk(beats, [0, 500, 1000, 2000]), isTrue);
    expect(rhythmOk(beats, [0, 300, 610, 1190]), isTrue); // plus vite, toujours juste
    expect(rhythmOk(beats, [0, 500, 1000, 1500]), isFalse); // blanche trop courte
    expect(rhythmOk(beats, [0, 500, 1000]), isFalse); // une note manque
    expect(rhythmOk(const [0.5, 0.5, 1, 1], [0, 250, 500, 1000]), isTrue);
    expect(pianoVars('rythme', '1 1 2')['mot'], 'noire, noire, blanche');
  });

  testWidgets('les figures de note se dessinent', (t) async {
    for (final b in [0.5, 1.0, 2.0, 3.0, 4.0]) {
      await t.pumpWidget(MaterialApp(home: Center(child: SizedBox(width: 40, height: 70, child: CustomPaint(painter: NoteFigurePainter(b))))));
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(MaterialApp(home: Center(child: SizedBox(width: 360, height: 190, child: CustomPaint(painter: StaffPainter(parseNote('do3'), bass: true))))));
    expect(t.takeException(), isNull);
  });

  testWidgets('la partition se dessine : airs, main gauche, rythme, en cours et finie, étroite et large', (t) async {
    for (final cible in ['clair-de-la-lune', 'frere-jacques@sol4', 'clair-de-la-lune@do3']) {
      final task = pianoTask('air', cible);
      for (final w in [360.0, 1100.0]) {
        for (final done in [0, 3, task.notes.length - 1]) {
          await t.pumpWidget(MaterialApp(
            home: Center(
              child: SizedBox(
                width: w,
                height: 200,
                child: CustomPaint(
                  painter: ScorePainter(
                    notes: task.notes,
                    beats: task.beats,
                    done: done,
                    bass: task.notes.reduce((a, b) => a > b ? a : b) < 60,
                    labels: [for (final m in task.notes) noteName(m)],
                  ),
                ),
              ),
            ),
          ));
          expect(t.takeException(), isNull, reason: '$cible $w $done');
        }
      }
    }
    final r = pianoTask('rythme', '0.5 0.5 1 2 3 4');
    await t.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 500,
          height: 180,
          child: CustomPaint(painter: ScorePainter(notes: r.notes, beats: r.beats, done: 2, rhythmOnly: true, labels: const ['a', 'b', 'c', 'd', 'e', 'f'], finished: true)),
        ),
      ),
    ));
    expect(t.takeException(), isNull);
  });
}
