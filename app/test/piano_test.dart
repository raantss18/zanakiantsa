import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/activities/piano.dart';
import 'package:zanakiantsa/audio/piano_sound.dart';
import 'package:zanakiantsa/core/piano.dart';

import '../tool/build_content.dart' as build;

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
    expect(
      sol.map((n) => n.$1).reduce((a, b) => a > b ? a : b),
      parseNote('ré5'),
    );
    expect(melodyOf('clair-de-la-lune:2@do3').first.$1, parseNote('do3'));
    expect(
      pianoVars('air', 'clair-de-la-lune:1@do3')['mot'],
      'le début de « Au clair de la lune »',
    );
  });

  test('rythme : juste à toute vitesse, faux si une blanche est jouée comme une noire', () {
    const beats = [1.0, 1.0, 2.0, 1.0];
    expect(rhythmOk(beats, [0, 500, 1000, 2000]), isTrue);
    expect(
      rhythmOk(beats, [0, 300, 610, 1190]),
      isTrue,
    ); // plus vite, toujours juste
    expect(
      rhythmOk(beats, [0, 500, 1000, 1500]),
      isFalse,
    ); // blanche trop courte
    expect(rhythmOk(beats, [0, 500, 1000]), isFalse); // une note manque
    expect(rhythmOk(const [0.5, 0.5, 1, 1], [0, 250, 500, 1000]), isTrue);
    expect(pianoVars('rythme', '1 1 2')['mot'], 'noire, noire, blanche');
  });

  testWidgets('les figures de note se dessinent', (t) async {
    for (final b in [0.5, 1.0, 2.0, 3.0, 4.0]) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 40,
              height: 70,
              child: CustomPaint(painter: NoteFigurePainter(b)),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 360,
            height: 190,
            child: CustomPaint(
              painter: StaffPainter(parseNote('do3'), bass: true),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'la partition se dessine : airs, main gauche, rythme, en cours et finie, étroite et large',
    (t) async {
      for (final cible in [
        'clair-de-la-lune',
        'frere-jacques@sol4',
        'clair-de-la-lune@do3',
      ]) {
        final task = pianoTask('air', cible);
        for (final w in [360.0, 1100.0]) {
          for (final done in [0, 3, task.notes.length - 1]) {
            await t.pumpWidget(
              MaterialApp(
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
              ),
            );
            expect(t.takeException(), isNull, reason: '$cible $w $done');
          }
        }
      }
      final r = pianoTask('rythme', '0.5 0.5 1 2 3 4');
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 500,
              height: 180,
              child: CustomPaint(
                painter: ScorePainter(
                  notes: r.notes,
                  beats: r.beats,
                  done: 2,
                  rhythmOnly: true,
                  labels: const ['a', 'b', 'c', 'd', 'e', 'f'],
                  finished: true,
                ),
              ),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    },
  );

  // ADR 0091 : accords et deux mains.
  test('accord : moments, notes de chaque moment, durées', () {
    final t = pianoTask('accord', 'do3+do4 mi4:2 sol4+do4+mi4');
    expect(t.steps, 3);
    expect(t.stepNotes(0), [48, 60]);
    expect(t.stepNotes(1), [64]);
    expect(t.stepNotes(2), [60, 64, 67]);
    expect(t.beats, [1, 1, 2, 1, 1, 1]);
    expect(t.grandStaff, isTrue);
    expect(
      pianoVars('accord', 'do4+mi4+sol4 la3+do4+mi4')['mot'],
      'do-mi-sol, la-do-mi',
    );
    expect(() => pianoTask('accord', 'do4+do4'), throwsFormatException);
    // Une note par moment ailleurs : les suites ne changent pas.
    final s = pianoTask('suite', 'do4 ré4');
    expect(s.steps, 2);
    expect(s.stepNotes(1), [62]);
  });

  test('deux portées seulement quand la main gauche joue : un si3 sous un accord reste en clé de sol', () {
    expect(pianoTask('accord', 'si3+ré4+sol4').grandStaff, isFalse);
    expect(pianoTask('suite', 'do3 ré3').grandStaff, isFalse);
    expect(pianoTask('suite', 'do3 do4').grandStaff, isTrue);
  });

  final content =
      jsonDecode(File('assets/content/piano.json').readAsStringSync()) as Map;
  final skills = [
    for (final s in content['competences'] as List)
      Map<String, dynamic>.from(s as Map),
  ];
  test(
    'les leçons d\'accords et à deux mains se jouent avec cinq doigts par main',
    () {
      final lessons = skills
          .where((s) => s['parametres']['mode'] == 'accord')
          .toList();
      expect(lessons.length, greaterThanOrEqualTo(3));
      for (final s in lessons) {
        for (final c in s['parametres']['cibles'] as List) {
          final t = pianoTask('accord', c as String);
          for (var g = 0; g < t.steps; g++) {
            final ms = t.stepNotes(g);
            final left = ms.where((m) => t.grandStaff && m < 60).toList();
            final right = ms.where((m) => !t.grandStaff || m >= 60).toList();
            // Une main ne joue pas deux fois la même touche, et tient dans une quinte (cinq doigts) ou une sixte.
            for (final hand in [left, right]) {
              if (hand.length > 1) {
                expect(
                  hand.last - hand.first,
                  lessThanOrEqualTo(9),
                  reason: '${s['id']} $c',
                );
              }
            }
            // Deux mains : la gauche dans le grave, de fa2 (quinte fa-do, ADR 0097) à sol3.
            for (final m in left) {
              expect(m, inInclusiveRange(41, 55), reason: '${s['id']} $c');
            }
          }
        }
      }
    },
  );

  test(
    'les accords nommés sont justes : do, fa, sol majeurs ; la, ré, mi mineurs',
    () {
      Set<int> classes(String c) => {
        for (final m in pianoTask('accord', c).notes) m % 12,
      };
      expect(classes('do4+mi4+sol4'), {0, 4, 7});
      expect(classes('do4+fa4+la4'), {5, 9, 0}); // fa-la-do, renversé
      expect(classes('si3+ré4+sol4'), {7, 11, 2}); // sol-si-ré, renversé
      expect(classes('la3+do4+mi4'), {9, 0, 4});
      expect(classes('ré4+fa4+la4'), {2, 5, 9});
      expect(classes('mi4+sol4+si4'), {4, 7, 11});
    },
  );

  testWidgets(
    'accords et deux portées se dessinent : en cours, à moitié joué, fini, étroit et large',
    (t) async {
      for (final c in [
        'do3+do4 do4 do4 ré4 do3+mi4:2 sol3+ré4:2',
        'do4+mi4+sol4:2 do4+fa4+la4:2 si3+ré4+sol4:2 do4+mi4+sol4:2',
        'do3 ré3 mi3 do4 ré4 mi4',
      ]) {
        final task = c.contains('+')
            ? pianoTask('accord', c)
            : pianoTask('suite', c);
        for (final w in [360.0, 1100.0]) {
          for (final done in [0, 1, task.steps - 1]) {
            await t.pumpWidget(
              MaterialApp(
                home: Center(
                  child: SizedBox(
                    width: w,
                    height: 290,
                    child: CustomPaint(
                      painter: ScorePainter(
                        notes: task.notes,
                        beats: task.beats,
                        groups: task.groups,
                        got: {task.groups.indexOf(done)},
                        grand: task.grandStaff,
                        done: done,
                        lit: done,
                        labels: [
                          for (final (i, m) in task.notes.indexed)
                            task.groups.indexOf(task.groups[i]) == i
                                ? noteName(m)
                                : '',
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            expect(t.takeException(), isNull, reason: '$c $w $done');
          }
        }
      }
    },
  );

  test(
    'doigté : « do4/1 » donne la note et le doigt ; sans doigt, pas de doigté',
    () {
      final t = pianoTask('suite', 'do4/1 ré4/2 fa4/1');
      expect(t.notes, [60, 62, 65]);
      expect(t.fingers, [1, 2, 1]);
      expect(pianoTask('suite', 'do4 ré4').fingers, isNull);
      expect(pianoVars('suite', 'do4/1 ré4/2')['mot'], 'do ré');
    },
  );

  test('gammes : majeures, et un doigté jouable (le pouce passe sous le 2, le 3 ou le 4, jamais le 5)', () {
    final lessons = skills
        .where(
          (s) =>
              !'${s['id']}'.startsWith('arpeges') &&
              s['id'] != 'basse-alberti' &&
              // Le doigté « do4/1 » est en mode suite ; « 4/4 » est un chiffrage de rythme (ADR 0098).
              s['parametres']['mode'] == 'suite' &&
              (s['parametres']['cibles'] as List).any(
                (c) => '$c'.contains('/'),
              ),
        )
        .toList();
    expect(
      lessons.map((s) => s['id']),
      containsAll([
        'passage-du-pouce',
        'gamme-do',
        'gamme-do-main-gauche',
        'gamme-sol',
        'gamme-re',
        'gamme-fa',
        'gamme-si-bemol',
        'gamme-la-mineur',
        'gamme-la-mineur-main-gauche',
        'gammes-mi-re-mineur',
      ]),
    );
    for (final s in lessons) {
      final id = s['id'] as String,
          left = id.contains('main-gauche'),
          minor = id.contains('mineur');
      for (final c in s['parametres']['cibles'] as List) {
        final t = pianoTask('suite', c as String);
        final f = t.fingers!;
        expect(f.every((x) => x != null), isTrue, reason: c);
        for (var i = 0; i + 1 < t.notes.length; i++) {
          final step = t.notes[i + 1] - t.notes[i];
          // Le pas de la 6e à la 7e note d'une gamme mineure harmonique : un ton et demi (seconde augmentée).
          expect(
            step.abs(),
            inInclusiveRange(1, minor ? 3 : 2),
            reason: '$id $c : note $i',
          );
          // Vers le petit doigt (main droite qui monte, main gauche qui descend) ou vers le pouce.
          final out = (step > 0) != left;
          final (a, b) = (f[i]!, f[i + 1]!);
          final ok = out
              ? b == a + 1 || (b == 1 && {2, 3, 4}.contains(a))
              : b == a - 1 || (a == 1 && {2, 3, 4}.contains(b));
          expect(ok, isTrue, reason: '$id $c : doigts $a puis $b');
        }
        // Une gamme entière qui monte : tons et demi-tons de la gamme majeure, doigté de pianoscales.org (ADR 0092, 0093).
        if (t.notes.length == 8 && t.notes.last - t.notes.first == 12) {
          final steps = [
            for (var i = 0; i < 7; i++) t.notes[i + 1] - t.notes[i],
          ];
          // Majeure, ou mineure naturelle ou harmonique (pianoscales.org, ADR 0092 à 0094).
          expect(
            steps,
            minor
                ? anyOf(
                    equals([2, 1, 2, 2, 1, 2, 2]),
                    equals([2, 1, 2, 2, 1, 3, 1]),
                  )
                : [2, 2, 1, 2, 2, 2, 1],
            reason: c,
          );
          final expected = left
              ? const [5, 4, 3, 2, 1, 3, 2, 1]
              : switch (t.notes.first % 12) {
                  5 => const [1, 2, 3, 4, 1, 2, 3, 4], // fa
                  10 => const [2, 1, 2, 3, 1, 2, 3, 4], // si♭
                  _ => const [
                    1,
                    2,
                    3,
                    1,
                    2,
                    3,
                    4,
                    5,
                  ], // do, sol, ré, et les mineures la, mi, ré
                };
          expect(f, expected, reason: c);
        }
        // Les touches noires s'écrivent comme dans la gamme : si♭ (et mi♭) en bémol ; fa♯, do♯, sol♯, ré♯ en dièse.
        final flatClasses = switch (id) {
          'gamme-fa' || 'gammes-mi-re-mineur' => const {10},
          'gamme-si-bemol' => const {10, 3},
          _ => const <int>{},
        };
        for (final m in t.notes.where(isBlack)) {
          expect(
            t.flats.contains(m),
            flatClasses.contains(m % 12),
            reason: '$id $c',
          );
        }
      }
    }
  });

  test(
    'accord avec une seconde : les deux notes voisines ne se recouvrent pas',
    () {
      // si-ré-fa-sol en clé de sol (pas : -1, 1, 3, 4), hampe vers le haut : sol passe à droite.
      const g7 = [-1.0, 1.0, 3.0, 4.0];
      expect([for (final x in g7) headShift(g7, x, true)], [0, 0, 0, 1]);
      // Hampe vers le bas : la note du bas de la seconde passe à gauche.
      expect([for (final x in g7) headShift(g7, x, false)], [0, 0, -1, 0]);
      // Trois notes voisines : une sur deux seulement change de côté.
      const cluster = [0.0, 1.0, 2.0];
      expect([for (final x in cluster) headShift(cluster, x, true)], [0, 1, 0]);
      // Accord en tierces : rien ne bouge.
      const triad = [0.0, 2.0, 4.0];
      expect([for (final x in triad) headShift(triad, x, true)], [0, 0, 0]);
    },
  );

  test('défilement : la note en cours garde la place de son ♯ après la clé (partition étroite en paysage)', () {
    // Mesures de l'émulateur du 2026-12-01 : partition de 420 px, interligne 24.
    const gap = 24.0, clefW = gap * 4.2, width = 420.0;
    // Première note blanche (mi), donc sans place réservée pour une altération ; fa♯ vient juste après.
    final xs = [for (var i = 0; i < 15; i++) clefW + gap * 1.5 + i * gap * 3.4];
    final total = xs.last + gap * 3.4;
    // La première note garde sa place (celle d'un ♯ est réservée à part, sharpFirst) ; les suivantes défilent.
    for (var i = 1; i < xs.length; i++) {
      final at = xs[i] - scoreScroll(xs, i, total, width, clefW, gap);
      // Le ♯ ou le ♭ se dessine à 2,3 interlignes avant la note : jamais sous la clé.
      expect(at - gap * 2.3, greaterThanOrEqualTo(clefW), reason: 'note $i');
      expect(at, lessThanOrEqualTo(width), reason: 'note $i');
    }
    expect(scoreScroll(xs, 3, 300, 420, clefW, gap), 0);
  });

  test(
    'bémols : si♭ s\'écrit et se nomme si♭, à la place du si sur la portée',
    () {
      final t = pianoTask('suite', 'la4 sib4 si♭4 do5');
      expect(t.notes, [69, 70, 70, 72]);
      expect(t.flats, {70});
      expect(t.nameOf(70), 'si♭');
      expect(t.nameOf(70, english: true), 'B♭');
      expect(noteName(70), 'la♯');
      expect(pianoVars('suite', 'fa4 sib4 mib5')['mot'], 'fa si♭ mi♭');
      expect(pianoTask('accord', 'sib3+ré4+fa4').flats, {58});
    },
  );

  test('arpèges : les notes de l\'accord, doigts 1 2 3 5 à droite, 5 4 2 1 à gauche (en montant)', () {
    for (final c in [
      for (final s in skills.where((s) => '${s['id']}'.startsWith('arpeges')))
        for (final c in s['parametres']['cibles'] as List)
          (s['id'] == 'arpeges-main-gauche', '$c'),
    ]) {
      final (left, cible) = c;
      final t = pianoTask('suite', cible);
      final root = t.notes.reduce(min);
      // Accord parfait : la tonique, la tierce (majeure ou mineure), la quinte, l'octave.
      final classes = {for (final m in t.notes) (m - root) % 12};
      expect(classes.difference({0, 3, 4, 7}), isEmpty, reason: cible);
      expect(
        classes.containsAll({0, 7}) &&
            (classes.contains(3) != classes.contains(4)),
        isTrue,
        reason: cible,
      );
      for (final (i, m) in t.notes.indexed) {
        // Ligne « 1231235 / 5421421 » de la page de Miami, une octave (ADR 0093, 0095).
        expect(t.fingers![i], switch ((m - root) % 12) {
          0 => (m == root) == left ? 5 : 1,
          3 || 4 => left ? 4 : 2,
          _ => left ? 2 : 3,
        }, reason: cible);
      }
    }
  });

  test('silences : le soupir et la demi-pause allongent l\'attente, ne se frappent pas et sont nommés', () {
    final t = pianoTask('rythme', '1 s1 2 s2 1');
    expect(t.notes.length, 3);
    expect(t.rests, {0: 1.0, 1: 2.0});
    expect([for (var i = 0; i < 3; i++) t.gapAfter(i)], [2.0, 4.0, 1.0]);
    expect(
      pianoVars('rythme', '1 s1 2 s2 1')['mot'],
      'noire, soupir, blanche, demi-pause, noire',
    );
    // Frappé sans attendre pendant le soupir : faux ; en l'attendant : juste.
    final gaps = [for (var i = 0; i < 3; i++) t.gapAfter(i)];
    expect(rhythmOk(gaps, [0, 1000, 3000]), isTrue);
    expect(rhythmOk(gaps, [0, 1000, 2000]), isFalse);
    expect(() => pianoTask('rythme', 's1 1'), throwsFormatException);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-silences');
    for (final c in s['parametres']['cibles'] as List) {
      expect(pianoTask('rythme', c as String).rests, isNotEmpty, reason: c);
    }
  });

  testWidgets(
    'silences dessinés : soupir et demi-pause, avec leur nom, étroit et large',
    (t) async {
      final task = pianoTask('rythme', '1 s1 2 s2 1 1');
      for (final w in [360.0, 1100.0]) {
        for (final done in [0, 2]) {
          await t.pumpWidget(
            MaterialApp(
              home: Center(
                child: SizedBox(
                  width: w,
                  height: 210,
                  child: CustomPaint(
                    painter: ScorePainter(
                      notes: task.notes,
                      beats: task.beats,
                      done: done,
                      rhythmOnly: true,
                      rests: task.rests,
                      restLabels: const {0: 'soupir', 1: 'demi-pause'},
                      labels: [for (final b in task.beats) rhythmNames[b]!.$1],
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(t.takeException(), isNull);
        }
      }
    },
  );

  test('partition : deux noms voisins ne se touchent pas (accord long, silence)', () {
    // « ré » (étroit) puis « do-sol-mi » (large) : la place tient compte des deux moitiés.
    final (xs, _, _) = scoreLayout(start: 0, widths: [40, 40], halves: [10, 50]);
    expect(xs[1] - xs[0], greaterThanOrEqualTo(10 + 50 + 18));
    // « noire », un silence « demi-pause », puis « blanche ».
    final (ys, rests, end) = scoreLayout(
      start: 0,
      widths: [40, 40],
      halves: [25, 30],
      rests: {0: (40, 45)},
    );
    expect(rests[0]! - ys[0], greaterThanOrEqualTo(25 + 45 + 18));
    expect(ys[1] - rests[0]!, greaterThanOrEqualTo(45 + 30 + 18));
    expect(end, greaterThan(ys[1]));
  });

  test('mesures : chiffrage, barres, et chaque mesure remplit le chiffrage', () {
    final t = pianoTask('rythme', '3/4 2 s1 | 1 1 1');
    expect(t.meter, 3);
    expect(t.bars, {0});
    expect(t.notes.length, 4);
    expect(t.gapAfter(0), 3.0);
    expect(pianoVars('rythme', '3/4 2 s1 | 1 1 1')['mot'], 'blanche, soupir, noire, noire, noire');
    expect(rhythmBars('4/4 2 1 1 | 3 s1'), [4.0, 4.0]);
    expect(() => pianoTask('rythme', '| 1 1'), throwsFormatException);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-mesures');
    final meters = <int>{};
    for (final c in s['parametres']['cibles'] as List) {
      final task = pianoTask('rythme', c as String);
      meters.add(task.meter!);
      expect(task.bars, isNotEmpty, reason: c);
      expect(rhythmBars(c).every((b) => b == task.meter), isTrue, reason: c);
    }
    expect(meters, {2, 3, 4});
  });

  testWidgets('mesures dessinées : chiffrage et barres, étroit et large', (t) async {
    final task = pianoTask('rythme', '4/4 1 s1 2 | 3 1 | 4');
    for (final w in [360.0, 1100.0]) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: w,
              height: 210,
              child: CustomPaint(
                painter: ScorePainter(
                  notes: task.notes,
                  beats: task.beats,
                  done: 1,
                  rhythmOnly: true,
                  rests: task.rests,
                  meter: task.meter,
                  bars: task.bars,
                  labels: [for (final b in task.beats) rhythmNames[b]!.$1],
                ),
              ),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    }
  });

  test('pause d\'une mesure entière : « | s4 | » dure tout le chiffrage, entre deux barres', () {
    final t = pianoTask('rythme', '3/4 1 1 1 | s4 | 3');
    expect(t.bars, {2});
    expect(t.measureRests, {2: 3.0});
    expect(t.rests, isEmpty);
    expect(t.gapAfter(2), 4.0); // la noire, puis trois temps de silence
    expect(rhythmBars('3/4 1 1 1 | s4 | 3'), [3.0, 3.0, 3.0]);
    expect(rhythmBars('4/4 2 2 | s4 | 4'), [4.0, 4.0, 4.0]);
    expect(pianoVars('rythme', '2/4 1 1 | s4 | 2')['mot'], 'noire, noire, pause, blanche');
    // Ailleurs, « s4 » reste une pause de quatre temps après la note.
    expect(pianoTask('rythme', '4 s4 2 2').rests, {0: 4.0});
    expect(() => pianoTask('rythme', '1 | s4 | 1'), throwsFormatException);
    // Le contrôle du contenu : seule dans sa mesure, jamais deux de suite, jamais un autre silence en début de mesure.
    expect(build.rhythmOk('3/4 1 1 1 | s4 | 3'), isTrue);
    expect(build.rhythmOk('2/4 2 | s4 | s4 | 2'), isFalse);
    expect(build.rhythmOk('4/4 2 2 | s4 2 | 4'), isFalse);
    expect(build.rhythmOk('4/4 2 2 | s2 2 | 4'), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-pause-mesure');
    final meters = <int>{};
    for (final c in s['parametres']['cibles'] as List) {
      final task = pianoTask('rythme', c as String);
      meters.add(task.meter!);
      expect(task.measureRests.values.single, task.meter, reason: c);
      expect(rhythmBars(c).every((b) => b == task.meter), isTrue, reason: c);
    }
    expect(meters, {2, 3, 4});
  });

  test('partition : la mesure de silence a deux barres, la pause entre elles', () {
    final bars = <(int, double)>[], measures = <int, double>{};
    final (xs, _, end) = scoreLayout(
      start: 0,
      widths: [40, 40],
      halves: [0, 0],
      bars: {0},
      barWidth: 30,
      measures: {0: (60, 0)},
      barsOut: bars,
      measuresOut: measures,
    );
    expect(bars, [(0, 40.0), (0, 130.0)]);
    expect(xs[1], 160);
    expect(measures[0]!, greaterThan(70));
    expect(measures[0]!, lessThan(130));
    expect(end, 200);
  });

  testWidgets('pause d\'une mesure dessinée : noire au milieu de la ligne, sans erreur', (t) async {
    final task = pianoTask('rythme', '4/4 2 2 | s4 | 4');
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 800,
            height: 210,
            child: CustomPaint(
              painter: ScorePainter(
                notes: task.notes,
                beats: task.beats,
                done: 0,
                rhythmOnly: true,
                meter: task.meter,
                bars: task.bars,
                measureRests: task.measureRests,
                measureRestLabel: 'pause',
                labels: [for (final b in task.beats) rhythmNames[b]!.$1],
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });

  test('partition : une barre de mesure prend sa place entre deux mesures', () {
    final (xs, _, end) = scoreLayout(start: 0, widths: [40, 40, 40], halves: [0, 0, 0], bars: {0}, barWidth: 20);
    expect(xs[1] - xs[0], 60);
    expect(xs[2] - xs[1], 40);
    expect(end, 140);
  });

  test('quintes : la main gauche tient une quinte juste (7 demi-tons) sous la mélodie', () {
    final s = skills.firstWhere((s) => s['id'] == 'quintes-main-gauche');
    for (final c in s['parametres']['cibles'] as List) {
      final t = pianoTask('accord', c as String);
      for (var g = 0; g < t.steps; g++) {
        final left = [
          for (final m in t.stepNotes(g))
            if (m < 60) m,
        ];
        if (left.isEmpty) continue;
        expect(left.length, 2, reason: '$c : moment $g');
        expect(left[1] - left[0], 7, reason: '$c : moment $g');
      }
      expect(t.notes.any((m) => m < 60), isTrue, reason: c);
    }
  });

  test('oreille : la question ne donne pas les notes ; chaque fragment part de do, en position de do', () {
    expect(pianoVars('oreille', 'do4 ré4')['mot'], '');
    expect(pianoVars('oreille', 'do4 ré4')['rep'], 'do ré');
    final s = skills.firstWhere((s) => s['id'] == 'oreille-position-do');
    for (final c in s['parametres']['cibles'] as List) {
      final t = pianoTask('oreille', c as String);
      expect(t.notes.first, 60, reason: c);
      expect(
        t.notes.every((m) => m >= 60 && m <= 67 && !isBlack(m)),
        isTrue,
        reason: c,
      );
      expect(
        t.accepts(1, t.notes[1] + 12),
        isFalse,
        reason: '$c : la hauteur exacte',
      );
    }
  });

  test('basse d\'Alberti : bas, haut, milieu, haut, sur un accord majeur, petit doigt en bas, pouce en haut', () {
    final s = skills.firstWhere((s) => s['id'] == 'basse-alberti');
    for (final c in s['parametres']['cibles'] as List) {
      final t = pianoTask('suite', c as String);
      expect(t.notes.length % 4, 0, reason: c);
      for (var i = 0; i < t.notes.length; i += 4) {
        final [lo, hi, mid, hi2] = t.notes.sublist(i, i + 4);
        // Ordre de la page Wikipédia (ADR 0096) : note basse, note haute, note intermédiaire, note haute.
        expect(hi2, hi, reason: c);
        expect(lo < mid && mid < hi, isTrue, reason: c);
        expect(hi - lo, lessThanOrEqualTo(9), reason: '$c : une main');
        // Un accord majeur, à l'état fondamental ou renversé.
        final classes = {
          for (final m in [lo, mid, hi]) m % 12,
        };
        expect(
          [
            for (final r in classes) {r, (r + 4) % 12, (r + 7) % 12},
          ].any((x) => x.containsAll(classes)),
          isTrue,
          reason: c,
        );
        expect(t.fingers!.sublist(i, i + 4), [5, 1, anyOf(2, 3), 1], reason: c);
      }
    }
  });

  test('renversements : toujours le même accord, la fondamentale, la tierce ou la quinte en bas', () {
    final s = skills.firstWhere((s) => s['id'] == 'renversements');
    final basses = <int>{};
    for (final c in s['parametres']['cibles'] as List) {
      final t = pianoTask('accord', c as String);
      for (var g = 0; g < t.steps; g++) {
        final n = t.stepNotes(g);
        expect(n.length, 3, reason: c);
        // Accord majeur : une des trois positions, rangée de bas en haut dans l'octave.
        final root = switch ([n[1] - n[0], n[2] - n[1]]) {
          [4, 3] => n[0], // état fondamental
          [3, 5] => n[2], // premier renversement : la tierce en bas
          [5, 4] => n[1], // deuxième renversement : la quinte en bas
          _ => fail('$c : moment $g, $n n\'est pas un accord majeur rangé'),
        };
        basses.add((n[0] - root) % 12);
        expect(n.last - n.first, lessThanOrEqualTo(9), reason: '$c : une main');
      }
    }
    expect(basses, {0, 4, 7});
  });

  test('sol 7 : sol si ré fa, puis l\'accord de do', () {
    final s = skills.firstWhere((s) => s['id'] == 'accord-septieme');
    var resolved = false;
    for (final c in s['parametres']['cibles'] as List) {
      final t = pianoTask('accord', c as String);
      for (var g = 0; g < t.steps; g++) {
        final cl = {for (final m in t.stepNotes(g)) m % 12};
        expect(
          cl.difference({7, 11, 2, 5}).isEmpty ||
              cl.difference({0, 4, 7}).isEmpty,
          isTrue,
          reason: c,
        );
        if (cl.length == 4 && g + 1 < t.steps) {
          expect(
            {for (final m in t.stepNotes(g + 1)) m % 12},
            {0, 4, 7},
            reason: c,
          );
          resolved = true;
        }
      }
      expect(
        t.grandStaff,
        isFalse,
        reason: '$c : une seule portée, main droite',
      );
    }
    expect(resolved, isTrue);
  });

  test('pause et demi-soupir (ADR 0108) : lus, nommés, et l\'attente suit leur durée', () {
    final t = pianoTask('rythme', '0.5 s0.5 1 2 s4 1');
    expect(t.rests, {0: 0.5, 2: 4.0});
    expect([for (var i = 0; i < 4; i++) t.gapAfter(i)], [1.0, 1.0, 6.0, 1.0]);
    expect(pianoVars('rythme', '0.5 s0.5 1 2 s4 1')['mot'], 'croche, demi-soupir, noire, blanche, pause, noire');
    expect(rhythmWords('2 s4 1 s0.5 1', english: true), ['half note', 'whole rest', 'quarter note', 'eighth rest', 'quarter note']);
    // Frappé sans attendre la pause : faux ; en l'attendant : juste.
    final g = [for (var i = 0; i < 4; i++) t.gapAfter(i)];
    expect(rhythmOk(g, [0, 500, 1000, 4000]), isTrue);
    expect(rhythmOk(g, [0, 500, 1000, 2000]), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-pause-demi-soupir');
    final cibles = [for (final c in s['parametres']['cibles'] as List) c as String];
    for (final c in cibles) {
      expect(pianoTask('rythme', c).rests, isNotEmpty, reason: c);
    }
    expect(cibles.any((c) => c.contains('s4')), isTrue);
    expect(cibles.any((c) => c.contains('s0.5')), isTrue);
  });

  testWidgets('pause suspendue sous la ligne, demi-pause posée dessus, demi-soupir dessiné', (t) async {
    Future<(bool, bool)> fill(double beats) async {
      final rec = ui.PictureRecorder();
      drawRest(Canvas(rec), const Offset(50, 50), 10, beats, const Color(0xFF000000));
      final img = await rec.endRecording().toImage(100, 100);
      final data = (await img.toByteData())!;
      bool at(int x, int y) => data.getUint8((y * 100 + x) * 4 + 3) > 0;
      return (at(50, 47), at(50, 53)); // au-dessus de la ligne, au-dessous
    }

    await t.runAsync(() async {
      expect(await fill(4), (false, true));
      expect(await fill(2), (true, false));
      final (up, down) = await fill(0.5);
      expect(up || down, isTrue);
    });
  });

  test('lecture (ADR 0109) : la question ne donne pas les notes ; deux portées quand elles vont des deux côtés', () {
    expect(pianoVars('lecture', 'do3 mi4'), {'mot': '', 'rep': 'do, mi'});
    final deux = skills.firstWhere((s) => s['id'] == 'lire-deux-portees');
    for (final c in deux['parametres']['cibles'] as List) {
      final t = pianoTask('lecture', c as String);
      expect(t.grandStaff, isTrue, reason: c);
      // Seulement les notes déjà lues : do3–sol3 en clé de fa, do4–sol4 en clé de sol.
      expect(t.notes.every((m) => (m >= 48 && m <= 55) || (m >= 60 && m <= 67)), isTrue, reason: c);
    }
    final suite = skills.firstWhere((s) => s['id'] == 'lire-a-la-suite');
    for (final c in suite['parametres']['cibles'] as List) {
      final t = pianoTask('lecture', c as String);
      expect(t.notes.length, 6, reason: c);
      expect(t.grandStaff, isFalse, reason: c);
      expect(t.notes.every((m) => m >= 60 && m <= 74 && !isBlack(m)), isTrue, reason: c);
    }
  });

  test('lecture chronométrée : temps au dixième, record seulement sans aide, leçon lire-vite', () {
    expect(chronoText(7449), '7,4 s');
    expect(chronoText(7451, english: true), '7.5 s');
    expect(chronoText(12000), '12,0 s');
    // Premier temps sans aide : c'est le record ; plus lent : le record reste ; avec aide : jamais de record.
    expect(chronoRecord(9000, null, helped: false), (best: 9000, beaten: true));
    expect(chronoRecord(9500, 9000, helped: false), (best: 9000, beaten: false));
    expect(chronoRecord(8000, 9000, helped: false), (best: 8000, beaten: true));
    expect(chronoRecord(5000, 9000, helped: true), (best: 9000, beaten: false));
    expect(chronoRecord(5000, null, helped: true), (best: null, beaten: false));
    final vite = skills.firstWhere((s) => s['id'] == 'lire-vite');
    expect(vite['parametres']['mode'], 'lecture');
    expect(vite['parametres']['chrono'], isTrue);
    for (final c in vite['parametres']['cibles'] as List) {
      final t = pianoTask('lecture', c as String);
      expect(t.notes.length, 8, reason: c);
      // Seulement des notes déjà lues : do3–sol3 (clé de fa), do4–ré5 (clé de sol), touches blanches.
      expect(t.notes.every((m) => !isBlack(m) && ((m >= 48 && m <= 55) || (m >= 60 && m <= 74))), isTrue, reason: c);
    }
  });

  // Émulateur, 2026-12-08 : « Lire en clé de fa » disait le sol « sur la 1re ligne », mais le sol lu (sol3) est dans
  // l'interligne du haut, au-dessus du fa (le sol de la 1re ligne est sol2).
  test('clé de fa : fa3 sur la 4e ligne, sol3 juste au-dessus, et le texte de la leçon le dit', () {
    expect(bassStep(parseNote('fa3')), 6); // lignes : 0, 2, 4, 6, 8
    expect(bassStep(parseNote('sol3')), 7);
    expect(bassStep(parseNote('sol2')), 0);
    final s = skills.firstWhere((s) => s['id'] == 'lire-cle-fa');
    final text = jsonEncode(s);
    expect(text.contains('1re ligne'), isFalse);
    expect(text.contains('interligne au-dessus du fa'), isTrue);
  });
  // ADR 0113 : la noire pointée dure un temps et demi ; le point se dessine et se nomme, la mesure se compte.
  test('noire pointée : nom, mesures, rythme frappé', () {
    expect(rhythmNames[1.5], ('noire pointée', 'dotted quarter note'));
    expect(build.rhythmOk('2/4 1.5 0.5 | 2'), isTrue);
    expect(build.rhythmOk('3/4 1.5 0.5 1 | 3'), isTrue);
    expect(build.rhythmOk('2/4 1.5 1 | 2'), isFalse);
    expect(build.rhythmOk('1.25 0.5'), isFalse);
    expect(rhythmBars('2/4 1.5 0.5 | 1 1'), [2.0, 2.0]);
    // Tempo de l'enfant : 500 ms le temps. Noire pointée 750 ms, croche 250 ms, juste ; deux noires égales, faux.
    expect(rhythmOk([1.5, 0.5, 2], [0, 750, 1000]), isTrue);
    expect(rhythmOk([1.5, 0.5, 2], [0, 500, 1000]), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-noire-pointee');
    for (final c in s['parametres']['cibles'] as List) {
      expect(build.rhythmOk(c as String), isTrue, reason: c);
      expect(pianoTask('rythme', c).beats.contains(1.5), isTrue, reason: c);
    }
  });
  // ADR 0114 : le triolet « t », trois croches dans un temps, « 3 » au-dessus de la note du milieu, « tri-o-let » dessous.
  test('triolets : lecture, mesures, syllabes, rythme frappé', () {
    final t = pianoTask('rythme', '2/4 t 1 | 2');
    expect(t.beats, [tripletBeat, tripletBeat, tripletBeat, 1.0, 2.0]);
    expect(t.bars, {3});
    expect(rhythmBars('2/4 t 1 | t t'), [2.0, 2.0]);
    expect(build.rhythmOk('2/4 t 1 | t t'), isTrue);
    expect(build.rhythmOk('2/4 t t t | 2'), isFalse);
    expect(rhythmLabels(t.beats), ['tri', 'o', 'let', 'noire', 'blanche']);
    expect(rhythmLabels(pianoTask('rythme', 't t').beats, english: true), ['trip', 'a', 'let', 'trip', 'a', 'let']);
    expect(tripletMarks(pianoTask('rythme', '1 t t').beats), [null, null, '3', null, null, '3', null]);
    expect(rhythmWords('t 1'), ['triolet', 'noire']);
    // 600 ms le temps : trois notes à 200 ms, juste ; le triolet frappé en noires (aussi long que la noire), faux.
    expect(rhythmOk(t.beats, [0, 200, 400, 600, 1200]), isTrue);
    expect(rhythmOk(t.beats, [0, 600, 1200, 1800, 2400]), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-triolets');
    for (final c in s['parametres']['cibles'] as List) {
      expect(build.rhythmOk(c as String), isTrue, reason: c);
    }
  });
  // ADR 0115 : la liaison « 2~ », la note suivante n'est pas refrappée, sa durée s'ajoute, même après une barre.
  test('liaisons : lecture, écarts de frappe, contrôle, mots', () {
    final t = pianoTask('rythme', '4/4 1 1 2~ | 2 2');
    expect(t.beats, [1.0, 1.0, 2.0, 2.0, 2.0]);
    expect(t.ties, {2});
    expect(t.bars, {2});
    expect(t.tapGaps, [1.0, 1.0, 4.0, 2.0]);
    expect(rhythmBars('4/4 1 1 2~ | 2 2'), [4.0, 4.0]);
    expect(build.rhythmOk('4/4 1 1 2~ | 2 2'), isTrue);
    expect(build.rhythmOk('1 1~'), isFalse); // rien à lier
    expect(build.rhythmOk('1~ s1 1'), isFalse); // un silence ne se lie pas
    expect(build.rhythmOk('1~ t 1'), isFalse);
    expect(rhythmWords('1 1~ 1'), ['noire', 'noire liée', 'noire']);
    expect(rhythmWords('2~ 1', english: true), ['half note tied', 'quarter note']);
    // 500 ms le temps : quatre frappes (la note liée ne se frappe pas), la tenue de quatre temps, juste ; cinq frappes
    // régulières comptées sur quatre écarts, faux.
    expect(rhythmOk(t.tapGaps, [0, 500, 1000, 3000]), isTrue);
    expect(rhythmOk(t.tapGaps, [0, 500, 1000, 2000]), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'rythme-liaisons');
    for (final c in s['parametres']['cibles'] as List) {
      expect(build.rhythmOk(c as String), isTrue, reason: c);
      expect(pianoTask('rythme', c).ties, isNotEmpty, reason: c);
      // Au moins trois frappes : avec deux, un seul écart, n'importe quel tempo passerait.
      expect(pianoTask('rythme', c).tapGaps.length, greaterThanOrEqualTo(3), reason: c);
    }
  });
  // ADR 0116 : les nuances s'entendent ; p doux, f fort, crescendo de doux à fort, decrescendo l'inverse.
  test('nuances : volumes, réponses proposées, mots, leçons', () {
    final p = pianoTask('nuance', 'p'), f = pianoTask('nuance', 'f mi4 ré4 do4');
    expect(p.notes, [60, 62, 64, 65, 67]);
    expect(f.notes, [64, 62, 60]);
    expect(p.gainOf(0), nuanceSoft);
    expect(f.gainOf(2), 1.0);
    final cresc = pianoTask('nuance', '<'), dec = pianoTask('nuance', '>');
    expect(cresc.gainOf(0), closeTo(nuanceSoft, 1e-9));
    expect(cresc.gainOf(4), closeTo(1.0, 1e-9));
    for (var i = 1; i < 5; i++) {
      expect(cresc.gainOf(i), greaterThan(cresc.gainOf(i - 1)));
      expect(dec.gainOf(i), lessThan(dec.gainOf(i - 1)));
    }
    expect(nuanceChoices('p'), ['p', 'f']);
    expect(nuanceChoices('>'), ['<', '>']);
    // La question ne dit jamais la nuance : c'est elle qu'on écoute.
    expect(pianoVars('nuance', 'p'), {'mot': '', 'rep': 'piano, doux'});
    expect(pianoVars('nuance', '<', english: true)['rep'], 'crescendo, louder and louder');
    expect(() => pianoTask('nuance', 'mf'), throwsFormatException);
    for (final id in ['nuances-piano-forte', 'nuances-crescendo']) {
      final s = skills.firstWhere((s) => s['id'] == id);
      final signs = {for (final c in s['parametres']['cibles'] as List) pianoTask('nuance', c as String).nuance};
      // Les deux réponses sont demandées, et la première question est celle que l'exemple décrit.
      expect(signs, nuanceChoices(signs.first!).toSet(), reason: id);
    }
    expect((skills.firstWhere((s) => s['id'] == 'nuances-piano-forte')['parametres']['cibles'] as List).first, 'p');
    expect((skills.firstWhere((s) => s['id'] == 'nuances-crescendo')['parametres']['cibles'] as List).first, '<');
  });

  // ADR 0117 : « mi4. » = note piquée ; relâchée avant staccatoMs, les autres tenues au moins heldMs.
  test('staccato : lecture, mots, seuils, leçon', () {
    final t = pianoTask('staccato', 'do4. ré4 mi4.');
    expect(t.notes, [60, 62, 64]);
    expect(t.staccato, {0, 2});
    expect(pianoVars('staccato', 'do4. ré4 mi4.')['mot'], 'do piqué, ré, mi piqué');
    expect(pianoVars('staccato', 'do4. ré4', english: true)['mot'], 'C staccato, D');
    expect(staccatoMs, lessThan(heldMs));
    expect(pianoTask('suite', 'do4 ré4').staccato, isEmpty);
    final s = skills.firstWhere((s) => s['id'] == 'staccato');
    for (final c in s['parametres']['cibles'] as List) {
      final task = pianoTask('staccato', c as String);
      // Toujours des deux : une note piquée et une tenue, pour sentir la différence.
      expect(task.staccato, isNotEmpty, reason: c);
      expect(task.staccato.length, lessThan(task.notes.length), reason: c);
    }
  });

  testWidgets('partition : points de staccato et nuances dessinés sans erreur', (t) async {
    for (final (task, nuance) in [
      (pianoTask('staccato', 'do4. ré4 sol4. do5.'), null),
      (pianoTask('nuance', 'p'), 'p'),
      (pianoTask('nuance', '<'), '<'),
      (pianoTask('nuance', '> do5 si4 la4 sol4'), '>'),
    ]) {
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 700,
              height: 210,
              child: CustomPaint(
                // Les nuances : aucune note à jouer (done -1) ; la partition s'affichait vide (émulateur, 2026-12-10).
                painter: ScorePainter(notes: task.notes, beats: task.beats, done: nuance == null ? 0 : -1, staccato: task.staccato, nuance: nuance, nuanceZone: nuance != null),
              ),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('clavier : le relâcher d\'une touche est signalé (staccato)', (t) async {
    final down = <int>[], up = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PianoKeyboard(low: 60, high: 67, names: true, onKey: down.add, onKeyUp: up.add),
        ),
      ),
    );
    final g = await t.startGesture(t.getCenter(find.bySemanticsLabel('mi').first));
    await t.pump(const Duration(milliseconds: 500));
    expect(down, [64]);
    expect(up, isEmpty);
    await g.up();
    await t.pump();
    expect(up, [64]);
  });
  // ADR 0118 : la liaison d'expression « (do4 ré4 mi4) », jouée legato ; le juge du toucher (staccato et legato).
  test('legato : lecture, mots, contrôle du contenu, leçon', () {
    final t = pianoTask('legato', '(do4 ré4 mi4) sol4.');
    expect(t.notes, [60, 62, 64, 67]);
    expect(t.slurs, {0, 1});
    expect(t.staccato, {3});
    expect(pianoVars('legato', '(do4 ré4 mi4) sol4.')['mot'], 'do, ré, mi liés, sol piqué');
    expect(pianoVars('legato', 'do4 (ré4 mi4)', english: true)['mot'], 'C, D, E slurred');
    expect(pianoTask('legato', '(do4 ré4) (mi4 fa4)').slurs, {0, 2});
    expect(() => pianoTask('legato', '(do4 ré4'), throwsFormatException);
    expect(() => pianoTask('legato', '(do4) ré4'), throwsFormatException);
    expect(build.legatoOk('(do4 ré4 mi4) sol4.'), isTrue);
    expect(build.legatoOk('do4 ré4'), isFalse); // pas de liaison
    expect(build.legatoOk('(do4 do4)'), isFalse); // même hauteur : une liaison de prolongation
    expect(build.legatoOk('(do4 ré4. mi4)'), isFalse);
    expect(build.legatoOk('((do4 ré4) mi4)'), isFalse);
    final s = skills.firstWhere((s) => s['id'] == 'legato');
    for (final c in s['parametres']['cibles'] as List) {
      expect(build.legatoOk(c as String), isTrue, reason: c);
      expect(pianoTask('legato', c).slurs, isNotEmpty, reason: c);
    }
  });

  test('juge du toucher : legato sans silence, staccato court, note tenue', () {
    // Legato : la suivante enfoncée pendant que la précédente est tenue.
    var j = ArticulationJudge(pianoTask('legato', '(do4 ré4 mi4)'));
    expect(j.press(60, 0), Touch.wait);
    expect(j.press(62, 300), Touch.next);
    expect(j.release(60, 320), Touch.wait); // l'ancienne touche lâchée après : rien à dire
    expect(j.press(64, 600), Touch.next);
    expect(j.release(62, 620), Touch.wait);
    expect(j.release(64, 900), Touch.next);
    expect(j.done, 3);
    // Un tout petit silence est permis ; un vrai silence fait reprendre la note d'avant.
    j = ArticulationJudge(pianoTask('legato', '(do4 ré4 mi4)'));
    j.press(60, 0);
    expect(j.release(60, 300), Touch.next);
    expect(j.press(62, 300 + legatoGapMs), Touch.wait);
    expect(j.release(62, 600), Touch.next);
    expect(j.done, 2);
    expect(j.press(64, 600 + legatoGapMs + 1), Touch.gap);
    expect(j.done, 1);
    // Staccato : relâchée vite, juste ; tenue, trop longue. Sans point : tenue, juste ; trop courte, non.
    j = ArticulationJudge(pianoTask('staccato', 'do4. ré4'));
    j.press(60, 0);
    expect(j.release(60, staccatoMs + 10), Touch.tooLong);
    expect(j.done, 0);
    j.press(60, 1000);
    expect(j.release(60, 1100), Touch.next);
    j.press(62, 1200);
    expect(j.release(62, 1300), Touch.tooShort);
    j.press(62, 1400);
    expect(j.release(62, 1400 + heldMs), Touch.next);
    expect(j.done, 2);
    expect(j.press(65, 2000), Touch.wrongNote);
    j.reset();
    expect(j.done, 0);
  });

  testWidgets('partition : liaisons d\'expression dessinées des deux côtés', (t) async {
    for (final c in ['(do4 ré4 mi4) sol4.', '(do5 si4 la4)', '(do4 ré4) (mi4 fa4)']) {
      final task = pianoTask('legato', c);
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 700,
              height: 210,
              child: CustomPaint(
                painter: ScorePainter(notes: task.notes, beats: task.beats, done: 0, staccato: task.staccato, slurs: task.slurs),
              ),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull, reason: c);
    }
  });
}
