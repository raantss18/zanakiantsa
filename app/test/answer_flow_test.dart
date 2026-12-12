import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/ui/session.dart';

/// « Même avec la bonne réponse, ça bloque » (Antsa, 2026-12-12, QCM du jour) : la séance attendait la fin de chaque
/// phrase après une réponse ; un moteur de synthèse qui ne signale pas la fin d'une phrase figeait l'écran jusqu'à 30 s,
/// sans rien pour avancer. ADR 0128.
void main() {
  test('la fin d\'une réponse attend au plus 3 à 12 s, quelle que soit la longueur du texte', () {
    expect(Attempt.answerCap(''), const Duration(seconds: 3));
    expect(Attempt.answerCap('Oui !' * 4), const Duration(milliseconds: 4500));
    expect(Attempt.answerCap('x' * 600), const Duration(seconds: 12));
  });

  test('une voix qui ne finit jamais ne retient pas la séance', () async {
    final watch = Stopwatch()..start();
    await waitAtMost(Completer<void>().future, const Duration(milliseconds: 300));
    expect(watch.elapsedMilliseconds, inInclusiveRange(250, 1500));
  });

  test('« Suivant » passe tout de suite', () async {
    final go = Completer<void>();
    final watch = Stopwatch()..start();
    Timer(const Duration(milliseconds: 50), go.complete);
    await waitAtMost(Completer<void>().future, const Duration(seconds: 12), skip: go.future);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('une erreur du son compte comme une fin', () async {
    final watch = Stopwatch()..start();
    await waitAtMost(Future<void>.error(StateError('lecteur absent')), const Duration(seconds: 12));
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('les réponses ne sont pas refusées pendant que l\'aide parle, et la séance a « Suivant »', () {
    final src = File('lib/ui/session.dart').readAsStringSync();
    // L'aide après une erreur ne garde pas la question occupée (busy) : la bonne réponse touchée pendant l'aide compte.
    expect(src.contains('await _help('), isFalse);
    expect(src.contains('unawaited(_help('), isTrue);
    // Après la réponse, toutes les attentes passent par _capped (plafonnées, écourtées par « Suivant »).
    final submit = src.substring(src.indexOf('Future<void> submit('), src.indexOf('Future<void> _help('));
    expect(RegExp(r'await (say|speech\.say|_sayAndRead|_readingTime)\(').hasMatch(submit.replaceAll(RegExp(r'_capped\(\(\) async \{[\s\S]*?\}, '), '')), isFalse);
    expect(src.contains('NextButton(attempt: a)'), isTrue);
    // Une question qui ne se prépare pas est sautée, jamais laissée à l'écran.
    expect(RegExp(r'attempt = _next\(\)').allMatches(src).length, 1, reason: 'seule la première question, à l\'ouverture');
  });

  test('pendant le cours, le dessin ne remonte pas l\'activité et « J\'ai compris » apparaît toujours', () {
    // 1.3.6 : l'activité, remplacée par le dessin puis remontée, redisait la question et effaçait la démonstration ;
    // `helpText!` levait une exception et le bouton « J'ai compris » n'apparaissait jamais (émulateur, 2026-12-12).
    final src = File('lib/ui/session.dart').readAsStringSync();
    final example = src.substring(src.indexOf('Future<void> _runExample()'), src.indexOf('Future<void> _readingTime('));
    expect(example.contains('helpText!'), isFalse);
    expect(src.contains('a.showTrace ? ('), isFalse, reason: 'le dessin se pose par-dessus, il ne remplace pas l\'activité');
    expect(src.contains('maintainState: true'), isTrue);
    expect(RegExp(r'whenComplete\(\(\) \{\s*if \(_closed\) return;\s*exampleDone = true;').hasMatch(src), isTrue);
  });
}
