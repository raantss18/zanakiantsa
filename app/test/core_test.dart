import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/core/events.dart';
import 'package:zanakiantsa/core/leitner.dart';
import 'package:zanakiantsa/core/mastery.dart';
import 'package:zanakiantsa/core/progress.dart';
import 'package:zanakiantsa/core/rules.dart';

final t0 = DateTime(2026, 11, 2, 10);

Answer ans(String skill, {bool correct = true, bool demo = false, DateTime? at}) =>
    Answer(skill: skill, attempts: 1, correct: correct, demonstrated: demo, millis: 1000, at: at ?? t0);

void main() {
  group('ADR 0006 — trois essais', () {
    test('démonstration avant 6 ans, indice seul à partir de 6 ans', () {
      expect(afterLastMiss(5), AfterLastMiss.demonstration);
      expect(afterLastMiss(6), AfterLastMiss.hintOnly);
      expect(afterLastMiss(9), AfterLastMiss.hintOnly);
    });
    test("l'aide monte à chaque erreur", () {
      expect([0, 1, 2, 3].map(helpAfter), [Help.none, Help.hint, Help.example, Help.last]);
      expect(maxAttempts, 3);
    });
  });

  group('ADR 0007 — maîtrise 4/5', () {
    test('moins de 5 réponses : pas maîtrisé', () {
      expect(isMastered(List.generate(4, (_) => ans('a'))), isFalse);
    });
    test('4 réussites sur les 5 dernières : maîtrisé', () {
      expect(isMastered([ans('a', correct: false), ans('a'), ans('a'), ans('a'), ans('a')]), isTrue);
    });
    test('3 sur 5 : pas maîtrisé ; seules les 5 dernières comptent', () {
      final three = [ans('a', correct: false), ans('a', correct: false), ans('a'), ans('a'), ans('a')];
      expect(isMastered(three), isFalse);
      expect(isMastered([...three, ans('a'), ans('a')]), isTrue);
    });
    test('une démonstration ne compte pas comme réussite', () {
      expect(isMastered([ans('a'), ans('a'), ans('a'), ans('a', demo: true), ans('a', demo: true)]), isFalse);
    });
  });

  group('ADR 0007 — Leitner', () {
    test('réussite : boîte suivante ; échec : boîte 1', () {
      final c1 = review(null, true, t0);
      expect(c1.box, 1);
      expect(c1.due, DateTime(2026, 11, 3));
      final c2 = review(c1, true, t0);
      expect((c2.box, c2.due), (2, DateTime(2026, 11, 4)));
      expect(review(c2, false, t0).box, 1);
    });
    test('la boîte 6 est un plafond (32 jours)', () {
      var c = review(null, true, t0);
      for (var i = 0; i < 10; i++) {
        c = review(c, true, t0);
      }
      expect(c.box, 6);
      expect(c.due, DateTime(2026, 12, 4));
    });
    test('ADR 0088 : réussie après plusieurs essais, même boîte ; manquée, deux boîtes en arrière', () {
      final box4 = ReviewCard(4, DateTime(2026));
      expect(review(box4, true, t0, attempts: 3).box, 4);
      expect(review(box4, true, t0, attempts: 3).due, DateTime(2026, 11, 10));
      expect(review(box4, true, t0).box, 5);
      expect(review(box4, false, t0).box, 2);
      expect(review(ReviewCard(1, DateTime(2026)), false, t0).box, 1);
    });
    test('échéance atteinte le jour même', () {
      final c = review(null, true, t0);
      expect(isDue(c, DateTime(2026, 11, 2, 23)), isFalse);
      expect(isDue(c, DateTime(2026, 11, 3, 0, 1)), isTrue);
    });
  });

  group('Progression', () {
    const skills = [SkillRef('a', []), SkillRef('b', ['a'])];
    test('au départ, toute la séance va à la première compétence ouverte', () {
      expect(Progress(skills, []).plan(t0), List.filled(questionsPerSession, 'a'));
    });
    test('b reste fermée tant que a n’est pas maîtrisée', () {
      final p = Progress(skills, List.generate(4, (_) => ans('a')));
      expect(p.unlocked(skills[1]), isFalse);
    });
    test('a maîtrisée : b ouverte ; révision de a due le lendemain, placée en premier', () {
      final p = Progress(skills, List.generate(5, (_) => ans('a')));
      expect(p.unlocked(skills[1]), isTrue);
      // ADR 0037 : la nouvelle compétence, entrelacée d'une question sur trois de ce qui est acquis.
      final today = p.plan(t0);
      expect(today.where((x) => x == 'b').length, greaterThanOrEqualTo(questionsPerSession * 2 ~/ 3));
      expect(today.contains('a'), isTrue);
      for (var i = 1; i < today.length - 1; i++) {
        expect(today[i - 1] == 'a' && today[i] == 'a', isFalse, reason: 'jamais deux révisions d\'affilée');
      }
      final tomorrow = p.plan(DateTime(2026, 11, 3, 9));
      expect(tomorrow.first, 'a');
      expect(tomorrow.length, questionsPerSession);
      expect(tomorrow.skip(1).toSet(), {'a', 'b'});
    });
    test('ADR 0037 — acquise en cours de séance : la suite passe à la compétence suivante', () {
      const three = [SkillRef('a', []), SkillRef('b', ['a']), SkillRef('c', ['b'])];
      final p = Progress(three, [...List.generate(5, (_) => ans('a')), ...List.generate(5, (_) => ans('b'))]);
      final plan = ['b', 'b', 'a', 'b', 'b', 'a', 'b', 'b'];
      expect(p.adapt(plan, 5, 'b', Random(1)), ['b', 'b', 'a', 'b', 'b', 'a', 'c', 'c']);
      // Pas encore acquise : rien ne change.
      expect(Progress(three, List.generate(5, (_) => ans('a'))).adapt(plan, 5, 'b', Random(1)), plan);
    });
  });

  group('ADR 0042 — défi et journal des erreurs', () {
    const skills = [SkillRef('a', [], level: 2), SkillRef('b', ['a'], level: 2), SkillRef('m', [], level: 1), SkillRef('n', [], level: 0)];
    test('pas de défi sans rien d\'acquis ; sinon 10 questions de ce qui est su', () {
      expect(Progress(skills, []).challengePlan(Random(1)), isNull);
      final p = Progress(skills, List.generate(5, (_) => ans('a')), startLevel: 2);
      final plan = p.challengePlan(Random(1))!;
      expect(plan.length, 10);
      // a (acquise) et m (le niveau juste en dessous de l'âge) ; jamais b (pas apprise) ni n (trop facile).
      expect(plan.toSet(), {'a', 'm'});
    });
    test('les erreurs expliquées passent par le journal sans se perdre', () {
      final a = Answer(skill: 'x', attempts: 2, correct: true, demonstrated: false, millis: 1, at: t0, errors: const ['Tu as ajouté.', 'Presque !'], challenge: true);
      final back = Answer.fromMap(a.toMap());
      expect(back.errors, ['Tu as ajouté.', 'Presque !']);
      expect(back.challenge, isTrue);
      expect(Answer.fromMap({...ans('y').toMap(), 'errors': null, 'challenge': null}).errors, isEmpty);
    });
  });
}
