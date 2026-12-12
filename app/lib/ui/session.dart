import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../activities/blocks.dart';
import '../activities/calcul.dart';
import '../activities/ce1.dart';
import '../activities/chess.dart';
import '../activities/code.dart';
import '../activities/explore.dart';
import '../activities/fractions.dart';
import '../activities/problem.dart';
import '../activities/quiz.dart';
import '../activities/choose.dart';
import '../activities/letters.dart';
import '../activities/listen.dart';
import '../activities/piano.dart';
import '../activities/motif.dart';
import '../activities/numbers.dart';
import '../activities/composer.dart';
import '../activities/denombrer.dart';
import '../app_state.dart';
import '../audio/sfx.dart';
import '../audio/voice.dart';
import '../content/content.dart';
import '../core/diagnostic.dart';
import '../core/events.dart';
import '../core/progress.dart';
import '../core/rewards.dart';
import '../core/rules.dart';
import '../l10n/l10n.dart';
import 'celebrate.dart';
import 'adaptive.dart';
import 'narrator.dart';
import 'sketch_view.dart';
import 'theme.dart';
import 'trace_view.dart';
import 'universe.dart';

/// Attend [f] au plus [cap], ou jusqu'à [skip] : une suite de phrases qui ne finit jamais (moteur de synthèse muet)
/// ne retient pas la séance (ADR 0128). Une erreur de [f] compte comme une fin.
Future<void> waitAtMost(Future<void> f, Duration cap, {Future<void>? skip}) => Future.any([
      f.catchError((Object e) => debugPrint('attente ignorée : $e')),
      Future<void>.delayed(cap),
      ?skip,
    ]);

/// Gère une question : essais, aide qui monte, démonstration ou indice final, retour, journal (ADR 0006–0008), et ce
/// que le bandeau narrateur affiche (ADR 0016).
class Attempt extends ChangeNotifier {
  Attempt(this.app, this.skill, this.question, this.onDone, this.onCorrect,
      {this.example = false, this.challenge = false, this.diagnostic = false, this.reminder = false, this.retry = false})
      : finished = example;

  /// Question de vérification d'un prérequis avant une notion nouvelle (ADR 0061) : une seule réponse, sans aide.
  final bool diagnostic;

  /// Question proche d'une question restée difficile, un peu plus tôt dans la séance (ADR 0071).
  final bool retry;

  /// Une pastille au-dessus de l'activité dit ce qu'est cette question (« À vérifier d'abord », « On réessaie »).
  bool get tagged => diagnostic || retry;

  /// Rappel d'un prérequis manqué au diagnostic (ADR 0061) : l'idée et l'exemple résolu, comme une découverte.
  final bool reminder;

  /// Question d'un défi (ADR 0042) ou du test de départ (ADR 0045) : notée comme telle dans le journal.
  final bool challenge;

  /// Ce que montraient les essais manqués (gardé dans le journal, ADR 0042).
  final errors = <String>[];

  /// Découverte guidée (ADR 0029) : l'idée, puis l'exemple résolu sous les yeux de l'enfant, sans réponse à donner
  /// ni journal ; « J'ai compris » mène aux vraies questions.
  final bool example;

  /// L'exemple est montré jusqu'au bout : le bouton « J'ai compris » apparaît.
  bool exampleDone = false;
  bool _exampleStarted = false;
  final AppState app;
  final Skill skill;
  final Question question;
  final VoidCallback onDone;
  final VoidCallback onCorrect;
  final _started = DateTime.now();
  final _rand = Random();
  late final Words words = app.wordsFor(skill);
  Timer? _helpTimer;

  /// La parole de cette question : coupée dès qu'on passe à la suivante ou qu'on quitte la séance.
  // Au piano, l'app se tait : la voix ne parle que si l'enfant touche le haut-parleur de la bulle (demande d'Antsa du
  // 2026-11-29 ; le micro ne l'entend plus non plus).
  late final Speech speech = app.voice.scope()..quiet = skill.activity == 'piano';

  int misses = 0;
  bool busy = false;
  bool finished;

  /// Vrai quand l'activité doit montrer la bonne réponse (moins de 6 ans, 3 essais manqués).
  bool demonstrate = false;

  /// Vrai quand l'enfant a trouvé : l'activité affiche sa réponse à la place du « ? ».
  bool solved = false;

  /// Clé de la phrase affichée dans le bandeau (consigne, puis question).
  String statementKey = 'consigne';

  /// Aide en cours : remplace l'énoncé dans la bulle.
  String? helpText;

  /// Texte écrit du bandeau.
  String get bandText => helpText ?? phrase(statementKey);

  String phrase(String key) => skill.say(key, question, words: words);

  /// Les phrases portent les mots de l'univers : l'identifiant de voix enregistrée en tient compte.
  String voiceId(String key) => '${skill.voiceId(key)}.${app.universe.id}';

  /// Domaine d'anglais : les mots entre « » sont dits par la voix anglaise (ADR 0022).
  /// La langue étudiée (ADR 0022, 0064) : l'anglais du domaine « L'anglais », ou le français des leçons de lecture et de
  /// grammaire quand l'app est en anglais. Si elle n'est pas celle de l'app, ses mots entre « » sont dits par sa voix.
  String? get _studied => skill.studied;
  bool get _english => _studied != null && _studied != appLang;

  Future<void> say(String key, {bool force = false}) => key == 'consigne' && !force && (example || busy || finished || misses > 0 || _closed)
      // Pendant l'exemple, la voix raconte l'idée et la démonstration, pas la consigne. Et si l'enfant a déjà répondu pendant
      // que la question était dite, la consigne ne vient pas couper « Bravo » ou l'explication de l'erreur (revue du 2026-11-14).
      ? Future.value()
      : _english ? speech.sayMixed(phrase(key), force: force, quoted: _studied!) : speech.say(phrase(key), id: voiceId(key), force: force);

  /// Affiche et dit une phrase de l'énoncé.
  /// [display] : la phrase écrite dans la bulle, si ce n'est pas celle qui est dite (quiz : la question est déjà écrite
  /// en grand sur la page, la bulle montre la consigne).
  Future<void> show(String key, {String? display}) {
    statementKey = display ?? key;
    _spokenKey = key;
    helpText = null;
    notifyListeners();
    final spoken = say(key);
    if (example && !_exampleStarted) {
      _exampleStarted = true;
      // Quoi qu'il arrive pendant le cours, « J'ai compris » finit par apparaître : sinon l'enfant reste bloqué (ADR 0128).
      spoken.then((_) => _runExample()).catchError((Object e) => debugPrint('cours : $e')).whenComplete(() {
        if (_closed) return;
        exampleDone = true;
        notifyListeners();
      });
    }
    return spoken;
  }

  /// La phrase dite par le dernier [show] (la question d'un quiz, quand la bulle montre la consigne).
  String? _spokenKey;

  /// « Réécouter » : une demande explicite, dite même voix coupée (ADR 0025).
  Future<void> listen() => helpText != null
      ? (_english ? speech.sayMixed(helpText!, force: true, quoted: _studied!) : speech.say(helpText!, force: true))
      : say(_spokenKey != null && statementKey == 'consigne' ? _spokenKey! : statementKey, force: true);

  Future<void> _record({required bool correct, required bool demonstrated}) => app.record(Answer(
        skill: skill.id,
        attempts: misses + (correct ? 1 : 0),
        correct: correct,
        demonstrated: demonstrated,
        millis: DateTime.now().difference(_started).inMilliseconds,
        at: DateTime.now(),
        errors: errors,
        challenge: challenge,
      ));

  /// Vrai pendant que le dessin du cours se trace à la place de l'activité (ADR 0126).
  bool showTrace = false;

  /// L'idée (si le contenu en a une), puis la démonstration jouée par l'activité, puis « J'ai compris ».
  Future<void> _runExample() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final idea = skill.idea == null ? null : fill(skill.idea!, question, words, vars: skill.vars(question));
    if (idea != null) {
      helpText = idea;
      // Le dessin fait à la main se trace pendant que l'idée est dite ; on lui laisse le temps de finir (ADR 0126).
      showTrace = skill.trace != null || skill.sketch.isNotEmpty;
      notifyListeners();
      final watch = Stopwatch()..start();
      await _sayAndRead(idea);
      if (showTrace) {
        final left = (skill.trace?.duration ?? sketchDuration(skill.sketch.length)) + const Duration(milliseconds: 1500) - watch.elapsed;
        if (left > Duration.zero) await Future<void>.delayed(left);
        showTrace = false;
      }
    }
    demonstrate = true;
    final shown = helpText = phrase('demonstration');
    notifyListeners();
    final watch = Stopwatch()..start();
    await say('demonstration');
    // Le texte gardé ici plutôt que relu dans la bulle : l'activité qui se remontait après le dessin effaçait la bulle, l'exception
    // arrêtait le cours et « J'ai compris » n'apparaissait jamais (1.3.6, émulateur, 2026-12-12, ADR 0128).
    await _readingTime(shown, watch.elapsed);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
  }

  /// Le temps de lire le texte affiché avant de passer à la suite, moins ce que la voix a déjà pris ([spoken]). Sans
  /// voix (coupée, ou pas de voix française sur l'appareil), l'idée ou l'explication défilait sans pouvoir être lue.
  Future<void> _readingTime(String text, [Duration spoken = Duration.zero]) {
    final left = Duration(milliseconds: (1500 + 60 * text.length).clamp(1500, 8000)) - spoken;
    return left > Duration.zero ? Future<void>.delayed(left) : Future.value();
  }

  /// Dit [text] (voix anglaise pour les passages entre « » en anglais), puis laisse le temps de le lire.
  Future<void> _sayAndRead(String text) async {
    final watch = Stopwatch()..start();
    await (_english ? speech.sayMixed(text, quoted: _studied!) : speech.say(text));
    await _readingTime(text, watch.elapsed);
  }

  /// Le temps qu'on laisse au plus à « Bravo » ou à la dernière aide avant de passer à la suite, quelle que soit la voix
  /// (≈ 10 caractères par seconde, entre 3 et 12 s). Avant, la question suivante attendait la fin de chaque phrase : un
  /// moteur de synthèse qui ne signale pas la fin d'une phrase laissait l'écran figé jusqu'à 30 s après une bonne
  /// réponse, sans bouton pour avancer (demande d'Antsa du 2026-12-12 : « même avec la bonne réponse, ça bloque »).
  static Duration answerCap(String text) => Duration(milliseconds: (2500 + 100 * text.length).clamp(3000, 12000));

  /// Écourte l'attente de fin de réponse : le bouton « Suivant » (ADR 0128).
  Completer<void>? _go;

  /// Vrai pendant la fin d'une réponse (bravo, dernière aide) : « Suivant » permet de ne pas attendre.
  bool get canSkip => finished && busy && !example;

  /// « Suivant » : passe tout de suite à la question suivante.
  void skip() {
    final c = _go;
    if (c != null && !c.isCompleted) c.complete();
  }

  /// Attend [f], mais au plus [answerCap] de [text], ou jusqu'à « Suivant ».
  Future<void> _capped(Future<void> Function() f, String text) {
    final go = _go = Completer<void>();
    return waitAtMost(f(), answerCap(text), skip: go.future);
  }

  /// Numéro de l'aide en cours : une nouvelle réponse rend l'aide précédente muette (elle ne touche plus à la bulle).
  int _helpTurn = 0;

  /// [why] : ce que cette réponse-là montre (« 72, ce serait 7 paquets de dix… »), dit avant l'aide (ADR 0029).
  Future<void> submit(bool ok, {String? why}) async {
    if (busy || finished) return;
    busy = true;
    _helpTimer?.cancel();
    _helpTurn++;
    notifyListeners();
    // try/finally : quoi qu'il arrive au son ou à l'enregistrement, l'écran redevient utilisable.
    try {
      if (ok) {
        finished = true;
        solved = true;
        helpText = null;
        statementKey = 'bravo';
        notifyListeners();
        await _record(correct: true, demonstrated: false);
        onCorrect();
        await _capped(() async {
          if (!speech.quiet) app.voice.success(app.universe.id);
          await Future<void>.delayed(sfxLength);
          await say('bravo');
          final enc = app.common.list('encouragements');
          final i = _rand.nextInt(enc.length);
          await speech.say(enc[i], id: 'commun.encouragements.$i');
        }, phrase('bravo'));
      } else if (diagnostic) {
        // Diagnostic : pas d'aide ni de nouvel essai ; le rappel vient juste après (ADR 0061).
        misses++;
        errors.add(why ?? phrase('indice'));
        finished = true;
        helpText = t('Pas encore : on revoit ça ensemble, juste après.');
        notifyListeners();
        await _record(correct: false, demonstrated: false);
        await _capped(() => speech.say(helpText!), helpText!);
      } else {
        misses++;
        // Sans explication propre à cette erreur, on garde le conseil de la compétence : c'est ce qu'il y a à revoir.
        errors.add(why ?? phrase('indice'));
        switch (helpAfter(misses)) {
          case Help.hint:
            unawaited(_help('indice', why: why, turn: _helpTurn));
          case Help.example:
            unawaited(_help('exemple', why: why, turn: _helpTurn));
          default:
            finished = true;
            if (afterLastMiss(app.age) == AfterLastMiss.demonstration) {
              demonstrate = true;
              helpText = phrase('demonstration');
              notifyListeners();
              await _record(correct: false, demonstrated: true);
              // Voix coupée, `say` revient tout de suite : on laisse quand même le temps de lire et de voir la démonstration.
              await _capped(() async {
                final w = Stopwatch()..start();
                await say('demonstration');
                await _readingTime(helpText!, w.elapsed);
                await Future<void>.delayed(const Duration(milliseconds: 800));
              }, helpText!);
            } else {
              // 6 ans et plus : un indice, jamais la réponse (ADR 0006).
              helpText = phrase('indice');
              notifyListeners();
              await _record(correct: false, demonstrated: false);
              await _capped(() async {
                final w = Stopwatch()..start();
                await speech.say(app.common.text('apres_indice'), id: 'commun.apres_indice');
                await say('indice');
                // Voix coupée : le dernier indice restait 0,7 s à l'écran. Il reste le temps d'être lu.
                await _readingTime(helpText!, w.elapsed);
              }, helpText!);
            }
        }
      }
    } catch (e) {
      // Une erreur d'enregistrement (stockage plein…) ne doit pas figer la question : la séance continue.
      debugPrint('réponse : $e');
    } finally {
      busy = false;
      _go = null;
      notifyListeners();
    }
    if (finished) onDone();
  }

  /// L'aide après une erreur (pas la dernière). Elle se dit pendant que l'enfant peut déjà répondre de nouveau : avant,
  /// les réponses étaient refusées tant que l'aide parlait, et la bonne réponse touchée à ce moment-là ne faisait rien
  /// (ADR 0128). Une nouvelle réponse coupe la voix ([Voice.say] arrête la phrase en cours) et rend cette aide muette.
  Future<void> _help(String key, {String? why, required int turn}) async {
    bool stale() => turn != _helpTurn || _closed;
    // D'abord ce que montre la réponse (si on sait le dire), puis l'aide : une idée à la fois, en grand dans la bulle.
    if (why == null) {
      helpText = phrase(key);
      notifyListeners();
      await speech.say(app.common.text('encore'), id: 'commun.encore');
    } else {
      helpText = why;
      notifyListeners();
      // On laisse le temps de lire l'explication avant l'aide.
      await _sayAndRead(why);
      if (stale()) return;
      helpText = phrase(key);
      notifyListeners();
    }
    if (stale()) return;
    final text = helpText;
    await say(key);
    if (stale()) return;
    // L'aide reste quelques secondes après la voix, puis l'énoncé revient.
    _helpTimer = Timer(const Duration(seconds: 5), () {
      if (helpText == text && !finished) {
        helpText = null;
        notifyListeners();
      }
    });
  }

  /// Fermée (question suivante, retour) : les suites encore en route (voix, aide, minuteur) ne touchent plus à rien.
  /// Vu sur la tablette le 2026-11-08 : « A Attempt was used after being disposed », quand l'enfant passe à la suite
  /// pendant que la voix parle encore.
  bool _closed = false;
  bool get closed => _closed;

  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _helpTimer?.cancel();
    speech.close();
    super.dispose();
  }
}

/// Une séance laissée en cours (ADR 0039, 0078) : le plan, la question où reprendre, les étoiles déjà gagnées, et ce qu'il
/// faut pour repartir au même endroit (vérification des prérequis en cours, notions déjà présentées). Gardée par enfant
/// jusqu'à la fin de la séance, même si l'enfant sort, change de domaine ou ferme l'app. Toutes les séances se
/// reprennent : parcours d'un domaine, leçon choisie, défi, test de départ, révision, défi du jour (demande d'Antsa,
/// 2026-11-15 : « reprendre au moment où l'enfant a quitté, même au milieu d'une épreuve »).
class SessionResume {
  const SessionResume(this.plan, this.index, this.stars,
      {this.kind = parcours,
      this.topic = '',
      this.lesson,
      this.firstTry = 0,
      this.diag = const [],
      this.introduced = const [],
      this.diagnosed = const [],
      this.day = 0});
  final List<String> plan;
  final int index, stars, firstTry;

  /// Sorte de séance : [parcours], [lecon], [defi], [test], [revision], [defiJour].
  final String kind;
  static const parcours = 'parcours', lecon = 'lecon', defi = 'defi', test = 'test', revision = 'revision', defiJour = 'defi-jour';
  final String topic;
  final String? lesson;

  /// Étapes de vérification des prérequis qui restaient (la question en cours d'abord), au format `check:id`.
  final List<String> diag;
  final List<String> introduced, diagnosed;

  /// Jour de l'enregistrement (révision et défi du jour ne se reprennent que le jour même).
  final int day;

  static String keyFor(String kind, String topic, String? lesson) => switch (kind) {
        parcours => 'reprise_$topic',
        lecon => 'reprise_lecon_$lesson',
        _ => 'reprise_${kind}_$topic',
      };

  String get key => keyFor(kind, topic, lesson);

  /// La dernière séance laissée en cours, tous domaines confondus : la carte « Reprendre » de l'accueil.
  static const lastKey = 'reprise_accueil';

  static int today([DateTime? now]) {
    final d = now ?? DateTime.now();
    return d.year * 10000 + d.month * 100 + d.day;
  }

  Map<String, Object?> toJson() => {
        'plan': plan,
        'index': index,
        'stars': stars,
        'kind': kind,
        'topic': topic,
        'lesson': lesson,
        'firstTry': firstTry,
        'diag': diag,
        'introduced': introduced,
        'diagnosed': diagnosed,
        'day': day,
      };

  static SessionResume? fromJson(Object? raw, {String? topic}) {
    if (raw is! Map) return null;
    List<String> strings(Object? v) => v is List ? [for (final x in v) if (x is String) x] : const [];
    final plan = strings(raw['plan']);
    final index = raw['index'], stars = raw['stars'];
    if (index is! int || stars is! int) return null;
    return SessionResume(plan, index, stars,
        kind: raw['kind'] as String? ?? parcours,
        topic: raw['topic'] as String? ?? topic ?? '',
        lesson: raw['lesson'] as String?,
        firstTry: raw['firstTry'] as int? ?? 0,
        diag: strings(raw['diag']),
        introduced: strings(raw['introduced']),
        diagnosed: strings(raw['diagnosed']),
        day: raw['day'] as int? ?? 0);
  }

  Future<void> save(AppState app, [String? legacyTopic]) async {
    await app.store.set(key, jsonEncode(toJson()));
    await app.store.set(lastKey, key);
  }

  static Future<void> clearKey(AppState app, String key) async {
    await app.store.set(key, '');
    if (await app.store.get(lastKey) == key) await app.store.set(lastKey, '');
  }

  static Future<void> clear(AppState app, String topic) => clearKey(app, keyFor(parcours, topic, null));

  /// La reprise du parcours de ce domaine, si elle est encore valable.
  static Future<SessionResume?> load(AppState app, String topic) => loadKey(app, keyFor(parcours, topic, null), topic: topic);

  /// La séance à proposer sur l'accueil (« Reprendre »), si elle est encore valable.
  static Future<SessionResume?> loadLast(AppState app) async {
    final key = await app.store.get(lastKey);
    if (key == null || key.isEmpty) return null;
    return loadKey(app, key);
  }

  static Future<SessionResume?> loadKey(AppState app, String key, {String? topic}) async {
    final raw = await app.store.get(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final r = fromJson(jsonDecode(raw), topic: topic);
      return r != null && r.validFor(app) ? r : null;
    } catch (_) {
      return null;
    }
  }

  /// Encore valable : toutes ses compétences existent, la séance n'est pas finie, et (parcours) elle convient toujours.
  bool validFor(AppState app) {
    if (index < 0 || index >= plan.length) return false;
    // Rien n'a encore été répondu : pas de reprise (une séance juste ouverte puis quittée se recommence).
    if (index == 0 && stars == 0 && diagnosed.isEmpty && introduced.isEmpty) return false;
    if (!plan.every(app.hasSkill)) return false;
    if (diag.any((d) => !app.hasSkill(d.split(':').last))) return false;
    if ((kind == revision || kind == defiJour) && day != today()) return false;
    if (kind == lecon && (lesson == null || !app.hasSkill(lesson!))) return false;
    if (kind != parcours) return true;
    if (!app.hasTopic(topic)) return false;
    final ids = {for (final s in app.topic(topic).skills) s.id};
    if (!plan.every(ids.contains)) return false;
    // L'âge ou la classe ont changé depuis (vu sur la tablette le 2026-11-08 : à 9 ans, la séance gardée à 5 ans reprenait
    // sur « Touche la syllabe ra ») : une séance qui contient des leçons devenues trop faciles ne reprend pas.
    final p = app.progressOf(app.topic(topic));
    if (plan.skip(index).any((id) => !p.inRange(id))) return false;
    // La notion travaillée par cette séance a été acquise entre-temps (leçon choisie, défi…) : la reprise reposerait des
    // questions sur ce qui est su (revue du 2026-11-14). Une nouvelle séance part de la notion suivante.
    final left = <String, int>{};
    for (final id in plan.skip(index)) {
      left[id] = (left[id] ?? 0) + 1;
    }
    if (left.entries.any((e) => e.value >= 2 && p.earned(e.key) && e.key != p.newSkill)) return false;
    return true;
  }
}

/// Record du défi d'un domaine (réussites du premier coup), null s'il n'y en a pas encore.
Future<int?> challengeRecord(AppState app, String topic) async => int.tryParse(await app.store.get('defi_$topic') ?? '');

/// Essais seulement : `--dart-define=DEV_SKILL=<id>,<id>…` fait jouer ces compétences, une question chacune. Vide en
/// version publiée.
const devSkill = String.fromEnvironment('DEV_SKILL');

/// Une séance de questions dans un domaine (ADR 0018). Le dessin a sa propre page (activities/draw.dart).
class SessionPage extends StatefulWidget {
  const SessionPage({super.key, required this.topic, this.resume, this.challenge = false, this.placement = false, this.lesson, this.mixed, this.review = false});

  /// Thèmes des séances qui mêlent les domaines (ADR 0071) : ce ne sont pas des domaines du contenu.
  static const reviewTheme = 'revision', dailyTheme = 'defi-jour';

  /// « À revoir aujourd'hui » : les révisions dues de tous les domaines, avec les aides habituelles.
  const SessionPage.review(List<String> plan, {super.key, this.resume})
      : topic = reviewTheme, mixed = plan, review = true, challenge = false, placement = false, lesson = null;

  /// Le défi du jour : huit questions de ce qui est acquis, tous domaines mêlés, sans aide ; on garde le record.
  const SessionPage.daily(List<String> plan, {super.key, this.resume})
      : topic = dailyTheme, mixed = plan, review = false, challenge = true, placement = false, lesson = null;

  /// Rouvre une séance gardée (carte « Reprendre » de l'accueil), quelle qu'en soit la sorte (ADR 0078).
  static SessionPage resumed(SessionResume r) => switch (r.kind) {
        SessionResume.revision => SessionPage.review(r.plan, resume: r),
        SessionResume.defiJour => SessionPage.daily(r.plan, resume: r),
        SessionResume.defi => SessionPage(topic: r.topic, challenge: true, resume: r),
        SessionResume.test => SessionPage(topic: r.topic, placement: true, resume: r),
        SessionResume.lecon => SessionPage(topic: r.topic, lesson: r.lesson, resume: r),
        _ => SessionPage(topic: r.topic, resume: r),
      };

  /// Plan imposé d'une séance qui mêle les domaines ; [topic] n'est alors pas un domaine du contenu.
  final List<String>? mixed;
  final bool review;
  final String topic;

  /// Leçon choisie par l'enfant dans « Tout explorer » (ADR 0065) : diagnostic de ses prérequis tant qu'elle n'est pas
  /// acquise, puis toujours le cours (idée et exemple résolu), puis ses questions.
  final String? lesson;

  /// Test de départ (ADR 0045) : deux questions par compétence pas encore acquise, dans l'ordre ; réussies du premier
  /// coup, elle est notée comme sue ; à la première hésitation, le test s'arrête et c'est là que l'enfant commence.
  final bool placement;

  /// Défi (ADR 0042) : 10 questions mêlées de ce qui est acquis, sans exemple ; on compte les réussites du premier
  /// coup et on garde le record.
  final bool challenge;

  /// Séance laissée en cours dans ce domaine : on la reprend à la même question (voir [SessionResume]).
  final SessionResume? resume;
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  late final AppState app = AppScope.of(context);
  late List<String> plan = devSkill.isNotEmpty
      ? devSkill.split(",")
      : widget.resume != null
          ? [...widget.resume!.plan]
      : widget.mixed != null
          ? [...widget.mixed!]
      : widget.challenge
          ? app.progressOf(app.topic(widget.topic)).challengePlan(Random()) ?? app.progressOf(app.topic(widget.topic)).plan(DateTime.now())
          : widget.placement
              ? app.progressOf(app.topic(widget.topic)).placementPlan() ?? app.progressOf(app.topic(widget.topic)).plan(DateTime.now())
              : widget.lesson != null
                  ? app.progressOf(app.topic(widget.topic)).focusPlan(widget.lesson!, Random())
                  : app.progressOf(app.topic(widget.topic)).plan(DateTime.now());

  /// La compétence nouvelle de la séance : dès qu'elle est acquise, la suite passe à la suivante (ADR 0037).
  late String? _target = _oneGo ? null : widget.lesson ?? app.progressOf(app.topic(widget.topic)).newSkill;

  /// Test de départ : les compétences sues, et celle où il s'est arrêté (null : rien manqué).
  final _known = <String>[];
  String? _stoppedAt;

  /// Ni reprise ni compétence cible : le défi et le test de départ se jouent d'une traite.
  bool get _oneGo => _test || widget.review;

  /// Défi ou test de départ : sans aide ni question proche, et noté comme tel dans le journal.
  bool get _test => widget.challenge || widget.placement;

  /// Notions déjà reposées dans cette séance, et les places du plan où une question proche a été glissée (ADR 0071).
  final _retried = <String>{};
  final _retryAt = <int>{};

  /// Défi : réussites du premier coup, et le record d'avant (pour dire « nouveau record ! »).
  late int firstTry = widget.resume?.firstTry ?? 0;
  int? _record;
  late final Rewards before = app.rewards;

  /// La parole de la séance (fin de séance, histoire…) : coupée quand on quitte la page.
  late final Speech speech = app.voice.scope();
  final _rand = Random();
  final _started = DateTime.now();
  late int index = widget.resume?.index ?? 0;
  late int stars = widget.resume?.stars ?? 0;
  Attempt? attempt;
  Question? _last;
  bool over = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (attempt == null) {
      attempt = _next();
      _music();
      if (widget.challenge) challengeRecord(app, widget.topic).then((r) => _record = r);
    }
  }

  /// Le piano en paysage (ADR 0084, demande d'Antsa : partition au-dessus, clavier plus petit mais lisible, sur toute la
  /// largeur) ; tout le reste de l'app reste en portrait.
  bool _landscape = false;
  void _orientation() {
    final piano = !over && attempt?.skill.activity == 'piano';
    if (piano == _landscape) return;
    _landscape = piano;
    SystemChrome.setPreferredOrientations(
      piano ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const [DeviceOrientation.portraitUp],
    );
  }

  /// Trame sonore : pas pendant un exercice d'écoute, où les sons sont la question (ADR 0025), ni au piano, où l'enfant
  /// joue (demande d'Antsa du 2026-11-29 : « la musique arrêtée pendant qu'on apprend au piano »).
  void _music() {
    _orientation();
    if (over || attempt?.skill.activity == 'ecouter' || attempt?.skill.activity == 'piano') {
      app.voice.stopMusic();
    } else {
      app.voice.startMusic(app.universe.id);
    }
  }

  /// Compétences déjà présentées dans cette séance (découverte guidée, ADR 0029).
  late final _introduced = <String>{...?widget.resume?.introduced};

  /// Diagnostic en cours avant une notion nouvelle (ADR 0061), et les notions déjà diagnostiquées dans la séance.
  late Diagnostic? _diagnostic = widget.resume == null || widget.resume!.diag.isEmpty ? null : Diagnostic.restore(widget.resume!.diag);
  late final _diagnosed = <String>{...?widget.resume?.diagnosed};

  /// L'étape de vérification en cours (null : une question du plan), gardée pour la reprise.
  DiagStep? _currentStep;

  /// La sorte de cette séance, pour sa reprise (ADR 0078).
  String get _kind => widget.mixed != null
      ? (widget.review ? SessionResume.revision : SessionResume.defiJour)
      : widget.challenge
          ? SessionResume.defi
          : widget.placement
              ? SessionResume.test
              : widget.lesson != null
                  ? SessionResume.lecon
                  : SessionResume.parcours;

  /// Le point de reprise, gardé après chaque réponse : si l'enfant sort maintenant, il reviendra à cette question, même
  /// au milieu d'une vérification, d'un défi ou d'une révision. Une notion dont le cours n'a pas été vu jusqu'au bout
  /// sera présentée de nouveau.
  void _saveResume() {
    if (devSkill.isNotEmpty || over) return;
    final a = attempt;
    final unseen = a != null && a.example && !a.exampleDone && _currentStep == null ? a.skill.id : null;
    SessionResume(plan, index, stars,
            kind: _kind,
            topic: widget.topic,
            lesson: widget.lesson,
            firstTry: firstTry,
            diag: [?_currentStep?.toString(), ...?_diagnostic?.saved],
            introduced: [for (final id in _introduced) if (id != unseen) id],
            diagnosed: [..._diagnosed],
            day: SessionResume.today())
        .save(app);
  }

  /// Une étape du diagnostic : question de vérification, ou rappel (exemple résolu) d'un prérequis manqué.
  Attempt _step(DiagStep st) {
    _currentStep = st;
    final skill = app.skill(st.skill);
    final q = skill.draw(_rand, last: _last, avoid: app.recentOf(skill.id));
    _last = q;
    late final Attempt a;
    a = Attempt(app, skill, q, _advance, () {
          if (mounted) setState(() => stars++);
        },
        challenge: st.kind == StepKind.check, diagnostic: st.kind == StepKind.check, example: st.kind == StepKind.reminder, reminder: st.kind == StepKind.reminder);
    return a;
  }

  /// [_next], sans exception : null si la question n'a pas pu se préparer (le diagnostic en cours est alors abandonné).
  Attempt? _safeNext() {
    try {
      return _next();
    } catch (e, st) {
      debugPrint('question ignorée : $e\n$st');
      _diagnostic = null;
      _currentStep = null;
      return null;
    }
  }

  Attempt _next() {
    final d = _diagnostic;
    if (d != null) {
      final st = d.next();
      if (st != null) return _step(st);
      _diagnostic = null;
    }
    _currentStep = null;
    final target = _target;
    if (devSkill.isEmpty && target != null) {
      final p = app.progressOf(app.topic(widget.topic));
      if (p.earned(target)) {
        plan = p.adapt(plan, index, target, _rand);
        _target = p.newSkill;
      }
    }
    final skill = app.skill(plan[index]);
    // Notion nouvelle : d'abord ses prérequis (ADR 0061), une seule fois par séance, jamais pendant un défi ou un test.
    final topic = app.topicOf(skill.id);
    final progress = app.progressOf(topic);
    final never = app.journal.every((x) => x.skill != skill.id || x.challenge);
    // Leçon choisie : diagnostic tant qu'elle n'est pas acquise, même si elle a déjà été commencée.
    final chosen = skill.id == widget.lesson;
    final first = !_oneGo && !_introduced.contains(skill.id) && (never || (chosen && !progress.earned(skill.id)));
    // Mode d'essai (DEV_SKILL, jamais publié) : chaque leçon de la liste sans son diagnostic, pour regarder chaque écran vite.
    if (devSkill.isEmpty && first && _diagnosed.add(skill.id)) {
      // Les prérequis sous le plancher de la classe ne sont jamais vérifiés : ils sont tenus pour acquis (ADR 0065).
      final pre = progress.checkable(prerequisitesToCheck(skill.ref, [for (final s in topic.skills) s.ref]));
      if (pre.isNotEmpty) {
        _diagnostic = Diagnostic(pre);
        return _step(_diagnostic!.next()!);
      }
    }
    final q = skill.draw(_rand, last: _last, avoid: app.recentOf(skill.id));
    _last = q;
    app.remember(skill.id, skill.signature(q));
    // Première rencontre (rien au journal hors défi et test de départ) : d'abord l'idée et un exemple résolu.
    // Leçon choisie : le cours à chaque fois, puisque l'enfant vient la (re)travailler.
    final example = !_oneGo && _introduced.add(skill.id) && (never || chosen);
    late final Attempt a;
    a = Attempt(app, skill, q, _advance, () {
          if (!mounted) return;
          setState(() {
            stars++;
            if (a.misses == 0) firstTry++;
          });
        }, example: example, challenge: _test, retry: !example && _retryAt.contains(index));
    return a;
  }

  /// « J'ai compris » : l'exemple laisse la place à une vraie question de la même compétence.
  void _understood() {
    final fresh = _safeNext();
    if (fresh == null) {
      _moveOn();
      return;
    }
    final old = attempt;
    setState(() => attempt = fresh);
    old?.dispose();
    _music();
    _saveResume();
  }

  Future<void> _advance() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final done = attempt;
    if (done != null && done.diagnostic) {
      _diagnostic?.answered(done.skill.id, ok: done.solved);
      final fresh = _safeNext();
      if (fresh == null) return _moveOn();
      final old = attempt;
      setState(() => attempt = fresh);
      old?.dispose();
      _music();
      _saveResume();
      return;
    }
    if (widget.placement) await _placementStep();
    // Question restée difficile : une question proche revient un peu plus loin, une fois par notion (ADR 0071).
    if (!_test && done != null && !done.example && devSkill.isEmpty && (!done.solved || done.misses >= 2) &&
        // Pas si cette réponse vient de faire acquérir la notion : la suite du plan passe alors à la notion suivante, et la
        // pastille « On réessaie » se posait sur une notion jamais manquée (revue du 2026-11-14).
        !app.progressOf(app.topicOf(done.skill.id)).earned(done.skill.id) &&
        _retried.add(done.skill.id)) {
      final before = plan.length;
      plan = Progress.withRetry(plan, index, done.skill.id);
      _retryAt.add(index + 3 > before ? before : index + 3);
    }
    await _moveOn();
  }

  /// La question suivante du plan, ou la fin de la séance. Une question qui ne peut pas se préparer (contenu abîmé…) est
  /// sautée : avant, l'exception laissait l'écran sur la question finie, sans rien pour avancer (ADR 0128).
  Future<void> _moveOn() async {
    if (!mounted || over) return;
    Attempt? fresh;
    var next = index;
    while (fresh == null && _stoppedAt == null && next + 1 < plan.length) {
      next++;
      index = next;
      fresh = _safeNext();
    }
    if (fresh == null) {
      if (devSkill.isEmpty) {
        SessionResume.clearKey(app, SessionResume.keyFor(_kind, widget.topic, widget.lesson));
        // Un test de départ qui a trouvé des compétences sues : la séance gardée du parcours ne convient plus.
        if (widget.placement && _known.isNotEmpty) SessionResume.clear(app, widget.topic);
      }
      // « Finie » dès maintenant : si l'enfant sort pendant les enregistrements qui suivent, la séance n'est pas comptée une
      // seconde fois comme interrompue (revue du 2026-11-14).
      over = true;
      if (widget.challenge) await _endChallenge();
      if (widget.mixed != null && widget.challenge) await app.finishDaily();
      await app.logSession(SessionLog(theme: widget.topic, started: _started, ended: DateTime.now()));
      if (!mounted) return;
      setState(() {});
      app.voice.stopMusic();
      app.voice.fanfare();
      await Future<void>.delayed(sfxLength);
      if (_oneGo) {
        await speech.say(_oneGoText);
        return;
      }
      await speech.say(app.common.text('fin_seance'), id: 'commun.fin_seance');
      final e = app.universeWords.episode(app.sessionsDone)!;
      await speech.say(app.universeWords.story[e], id: 'univers.${app.universe.id}.histoire.$e');
      if (app.rewards.unlockedSince(before)) {
        await speech.say(app.common.text('nouvel_autocollant'), id: 'commun.nouvel_autocollant');
      }
      await sayDayStatus(app, widget.topic, speech);
      return;
    }
    final old = attempt;
    setState(() => attempt = fresh);
    old?.dispose();
    _music();
    _saveResume();
  }

  /// Test de départ, après chaque question : hésitation (essai manqué) → on s'arrête là ; dernière question d'une
  /// compétence réussie du premier coup → elle est sue.
  Future<void> _placementStep() async {
    final a = attempt!;
    final id = plan[index];
    if (!a.solved || a.misses > 0) {
      _stoppedAt = id;
    } else if (index + 1 >= plan.length || plan[index + 1] != id) {
      _known.add(id);
      await app.place([id]);
    }
  }

  String get placementText {
    final start = _stoppedAt ?? app.progressOf(app.topic(widget.topic)).newSkill;
    final known = _known.length;
    final head = known == 0
        ? t('Pas de souci, on va l\'apprendre ensemble. ')
        : known > 1
            ? tf('Bravo, tu sais déjà {n} compétences : {list}. ', {'n': known, 'list': [for (final id in _known) app.skill(id).title].join(', ')})
            : tf('Bravo, tu sais déjà {n} compétence : {list}. ', {'n': known, 'list': [for (final id in _known) app.skill(id).title].join(', ')});
    return start == null ? head + t('Tu sais tout ce qu\'il y a ici !') : head + tf('Tu commences à : {skill}.', {'skill': app.skill(start).title});
  }

  String get _oneGoText => widget.review ? reviewText : widget.challenge ? challengeText : placementText;

  /// Fin de « À revoir aujourd'hui ».
  String get reviewText => tf('Révision finie : {score} sur {total} du premier coup. ', {'score': firstTry, 'total': plan.length}) +
      t('Ces notions reviendront juste avant que tu les oublies.');

  /// Fin de défi : le score, et le record s'il est battu.
  Future<void> _endChallenge() async {
    if (firstTry > (_record ?? -1)) await app.store.set('defi_${widget.topic}', '$firstTry');
  }

  String get challengeText {
    final record = _record;
    final beaten = record == null || firstTry > record;
    return tf('Défi : {score} sur {total} du premier coup. ', {'score': firstTry, 'total': plan.length}) +
        (beaten ? (record == null ? t('C\'est ton premier record !') : t('Nouveau record !')) : tf('Ton record : {record}.', {'record': record}));
  }

  @override
  void dispose() {
    speech.close();
    app.voice.stopMusic();
    if (_landscape) SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    attempt?.dispose();
    // Retour en cours de séance : le temps compte pour la journée, sans faire avancer l'histoire (ADR 0018).
    if (!over && (index > 0 || DateTime.now().difference(_started) > const Duration(seconds: 20))) {
      app.logSession(SessionLog(theme: widget.topic, started: _started, ended: DateTime.now(), complete: false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = app.universe;
    final a = attempt!;
    return MusicScope(
      resume: _music,
      child: Scaffold(
      body: UniverseBackground(
        universe: u,
        // Le cours (idée et exemple résolu, rappel d'un prérequis) sur une page de cahier ; les questions sur le décor du
        // monde (ADR 0078).
        lesson: !over && (a.example || a.reminder),
        child: SafeArea(
          // Paysage (ADR 0052, 0054) : le texte passe dans une colonne à gauche et l'activité prend toute la hauteur.
          child: LayoutBuilder(builder: (context, k) {
            // Au piano, pas de texte à côté : la partition et le clavier prennent toute la largeur (demande d'Antsa), sauf
            // sur un écran bas (SM-X135G en paysage, 433 dp) : la bulle au-dessus ne laissait que 80 dp à la partition
            // pendant le cours (émulateur, 2026-11-30, ADR 0091).
            final side = !over && activityBesideText(k.biggest) && (a.skill.activity != 'piano' || k.maxHeight < 560);
            // Pendant un exemple, le badge « Nouveau » et le bouton « J'ai compris » : sur la page, ou dans la colonne de
            // gauche quand l'échiquier a toute la hauteur.
            final badge = a.diagnostic
                ? _NewBadge(title: a.skill.title, label: t('À vérifier d’abord'), icon: Icons.fact_check_rounded)
                : a.retry
                    ? _NewBadge(title: a.skill.title, label: t('On réessaie'), icon: Icons.replay_rounded)
                : a.reminder
                    ? _NewBadge(title: a.skill.title, label: t('Rappel'), icon: Icons.lightbulb_rounded)
                    : a.example
                        ? _NewBadge(title: a.skill.title, label: t('Nouveau'))
                        : null;
            final understood = a.example
                ? ListenableBuilder(
                            listenable: a,
                            builder: (_, _) => AnimatedOpacity(
                              opacity: a.exampleDone ? 1 : 0,
                              duration: const Duration(milliseconds: 300),
                              child: IgnorePointer(
                                ignoring: !a.exampleDone,
                                child: Center(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: green,
                                      minimumSize: const Size(260, 76),
                                      textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 26, fontWeight: FontWeight.w700),
                                    ),
                                    onPressed: _understood,
                                    icon: const Icon(Icons.check_rounded, size: 40),
                                    // Sur une ligne, réduit s'il le faut : dans la colonne de gauche, le « ! » partait seul à la ligne
                                    // (émulateur au format SM-X135G, 2026-11-30).
                                    label: FittedBox(fit: BoxFit.scaleDown, child: Text(t("J'ai compris, à moi !"), maxLines: 1)),
                                  ),
                                ),
                              ),
                            ),
                          ) : null;
            // Dans la colonne de gauche, le texte prend toute la hauteur que le badge et le bouton laissent.
            final sideHeight = (k.maxHeight - 72 - (badge == null ? 0 : 56) - (understood == null ? 0 : 96)).clamp(narratorHeight, 420.0);
            final narrator = ListenableBuilder(
              listenable: a,
              builder: (_, _) => Narrator(
                universe: u,
                text: a.bandText,
                help: a.helpText != null,
                cheer: stars,
                onListen: a.listen,
                height: side ? sideHeight : narratorHeight,
                // Un long texte fait grandir la bulle (au plus 40 % de l'écran) ; au-delà il défile.
                maxHeight: side ? sideHeight : max(narratorHeight, k.maxHeight * 0.4),
              ),
            );
            final fills = activitiesThatFill.contains(a.skill.activity);
            final content = over
                  ? DayEnd(
                      theme: widget.topic,
                      again: widget.mixed != null
                          ? null
                          : () => Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => SessionPage(topic: widget.topic, challenge: widget.challenge))),
                      child: _oneGo
                          ? Text(_oneGoText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink, height: 1.25))
                          : _End(
                        stars: stars,
                        universe: u,
                        words: app.universeWords,
                        episode: app.universeWords.episode(app.sessionsDone)!,
                        newSticker: app.rewards.unlockedSince(before) ? u.stickers[app.rewards.stickers - 1] : null,
                      ),
                    )
                  // Pas de LayoutBuilder ici : imbriqué dans celui de la page, il restait bloqué dans la version publiée et la
                  // page ne passait plus à la question après « J'ai compris » (émulateur, 2026-11-16). La zone se calcule
                  // depuis la taille de la page et la vraie hauteur de la bulle, recalculée quand le texte change.
                  : ListenableBuilder(listenable: a, builder: (context, _) {
                      final w = k.maxWidth - (side ? sidePanelWidth(k.maxWidth) : 0);
                      final bubble = side
                          ? 0.0
                          : Narrator.heightFor(context, text: a.bandText, width: k.maxWidth, height: narratorHeight,
                              maxHeight: max(narratorHeight, k.maxHeight * 0.4), help: a.helpText != null);
                      final box = BoxConstraints.tight(Size(w, max(0.0, k.maxHeight - 72 - bubble)));
                      // La zone de l'activité : ce que le texte laisse (la bulle grandit avec un texte long, ADR 0078).
                      // La pastille « Nouveau / Rappel : titre » s'écrit en entier (deux lignes au plus) : coupée en « Continents et
                      // océa… », on ne savait plus de quoi parlait le rappel (capture d'Antsa, 2026-11-15).
                      final top = (a.example || a.tagged) && !side ? _NewBadge.heightFor(context, badge!, box.maxWidth - 24) + 8 : 0.0;
                      final area = Size(box.maxWidth, box.maxHeight - top - (a.example && !side ? 104 : 0));
                      final scale = activityScaleFor(area, a.skill.activity);
                      // Centrée en hauteur seulement là où elle est agrandie ou à côté du texte : ailleurs, rien ne change.
                      final room = !fills && (scale > 1 || side) ? (area.height - 8) / scale : null;
                      return Stack(children: [
                      Positioned.fill(
                        // Pendant l'exemple, l'activité laisse la place à la pastille « Nouveau » en haut et au bouton
                        // « J'ai compris » en bas (pas de chevauchement).
                        top: top,
                        bottom: a.example && !side ? 104 : 0,
                        // Le dessin du cours se pose par-dessus l'activité, qui reste montée (cachée) : remontée après le dessin, elle
                        // redisait la question et effaçait la démonstration de la bulle (ADR 0128).
                        child: Stack(fit: StackFit.expand, children: [
                        Visibility(visible: !a.showTrace, maintainState: true, maintainAnimation: true, maintainSize: true,
                        child: ScaledActivity(scale: scale, child: ActivityRoom(height: room, child: switch (a.skill.activity) {
                          'denombrer' => CountActivity(key: ObjectKey(a), attempt: a),
                          'composer' => ComposeActivity(key: ObjectKey(a), attempt: a),
                          'choisir' => ChooseActivity(key: ObjectKey(a), attempt: a),
                          'motif' => MotifActivity(key: ObjectKey(a), attempt: a),
                          'ecouter' => ListenActivity(key: ObjectKey(a), attempt: a),
                          'piano' => PianoActivity(key: ObjectKey(a), attempt: a),
                          'echecs' => ChessActivity(key: ObjectKey(a), attempt: a),
                          'probleme' => ProblemActivity(key: ObjectKey(a), attempt: a),
                          'batonnets' when a.skill.params['mode'] == 'casser' => BreakTenActivity(key: ObjectKey(a), attempt: a),
                          'batonnets' => SticksActivity(key: ObjectKey(a), attempt: a),
                          'paquets' => PacketsActivity(key: ObjectKey(a), attempt: a),
                          'groupes' || 'tables' => GroupsActivity(key: ObjectKey(a), attempt: a),
                          'partage' => ShareActivity(key: ObjectKey(a), attempt: a),
                          'programmer' => CodeActivity(key: ObjectKey(a), attempt: a),
                          'blocs' => BlocksActivity(key: ObjectKey(a), attempt: a),
                          'solide' => SolidActivity(key: ObjectKey(a), attempt: a),
                          'syllabes' => SyllablesActivity(key: ObjectKey(a), attempt: a),
                          'lettre' => LetterActivity(key: ObjectKey(a), attempt: a),
                          'tracer' => TraceActivity(key: ObjectKey(a), attempt: a),
                          'multibase' => MultibaseActivity(key: ObjectKey(a), attempt: a),
                          'posee' => ColumnOpActivity(key: ObjectKey(a), attempt: a),
                          'heure' => ClockActivity(key: ObjectKey(a), attempt: a),
                          'suite' => SequenceActivity(key: ObjectKey(a), attempt: a),
                          'fraction' => FractionActivity(key: ObjectKey(a), attempt: a),
                          'quiz' => QuizActivity(key: ObjectKey(a), attempt: a),
                          'planetes' => PlanetsActivity(key: ObjectKey(a), attempt: a),
                          'corps' => BodyActivity(key: ObjectKey(a), attempt: a),
                          _ => CalcActivity(key: ObjectKey(a), attempt: a),
                        }))),
                        if (a.showTrace) a.skill.trace != null ? TraceView(trace: a.skill.trace!) : SketchView(codes: a.skill.sketch),
                        ]),
                      ),
                      Positioned.fill(child: Celebration(trigger: stars, scene: u.scene)),
                      // Essais seulement (jamais publié) : passer à la compétence suivante pour regarder chaque écran.
                      if (devSkill.isNotEmpty) Positioned(left: 4, bottom: 4, child: FloatingActionButton.small(heroTag: 'devSkip', onPressed: _advance, child: const Icon(Icons.skip_next))),
                      // « Suivant » (ADR 0128) : pendant « Bravo » ou la dernière aide, l'enfant n'attend pas la fin de la voix.
                      Positioned(right: 16, bottom: 16, child: NextButton(attempt: a)),
                      if (a.tagged && !side)
                        Positioned(left: 12, right: 12, top: 4, child: Align(alignment: Alignment.centerLeft, child: badge!)),
                      if (a.example && !side) ...[
                        Positioned(left: 12, right: 12, top: 4, child: Align(alignment: Alignment.centerLeft, child: badge!)),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 16,
                          child: understood!,
                        ),
                      ],
                    ]);
                    });
            return Column(children: [
              SessionTopBar(
                onVoiceOn: () => attempt?.listen(),
                progress: over ? 1 : index / plan.length,
                stars: stars,
                universe: u,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              if (side)
                Expanded(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: sidePanelWidth(k.maxWidth),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(children: [
                          if (badge != null) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: Align(alignment: Alignment.centerLeft, child: badge)),
                          narrator,
                          if (understood != null) Padding(padding: const EdgeInsets.only(top: 8), child: understood),
                        ]),
                      ),
                    ),
                    Expanded(child: content),
                  ]),
                )
              else ...[
                if (!over) narrator,
                Expanded(child: content),
              ],
            ]);
          }),
        ),
      ),
    ),
    );
  }
}

/// ← retour (≠ Accueil), progression, étoiles de la séance (nombre écrit à côté de l'étoile).
class SessionTopBar extends StatelessWidget {
  const SessionTopBar({super.key, required this.progress, required this.stars, required this.universe, required this.onBack, this.onVoiceOn});
  final double progress;

  /// Appelé quand l'enfant rallume la voix (la consigne est redite).
  final VoidCallback? onVoiceOn;
  final int stars;
  final Universe universe;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
        child: Row(children: [
          Material(
            color: surface,
            shape: const CircleBorder(),
            elevation: 2,
            child: IconButton(
              tooltip: t('Retour'),
              iconSize: 32,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, color: ink),
            ),
          ),
          const SizedBox(width: 8),
          SoundToggles(onVoiceOn: onVoiceOn),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 18,
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(9), boxShadow: cardShadow),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 400),
                    widthFactor: progress.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: ColoredBox(color: universe.night ? universe.primary : universe.onCard),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: stars > 1 ? tf('{n} étoiles', {'n': stars}) : tf('{n} étoile', {'n': stars}),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(999), boxShadow: cardShadow),
              child: Row(children: [
                const Art('2b50', size: 30),
                const SizedBox(width: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, an) => ScaleTransition(scale: an, child: c),
                  child: Text('$stars', key: ValueKey(stars), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink)),
                ),
              ]),
            ),
          ),
        ]),
      );
}

/// Fin de séance : étoiles, épisode gagné du fil d'histoire (ADR 0017), nouvel autocollant éventuel, Accueil.
class _End extends StatelessWidget {
  const _End({required this.stars, required this.universe, required this.words, required this.episode, this.newSticker});
  final int stars;
  final Universe universe;
  final UniverseWords words;
  final int episode;
  final String? newSticker;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Art('2b50', size: 64),
          const SizedBox(width: 12),
          Text('× $stars', style: Theme.of(context).textTheme.displayLarge, semanticsLabel: stars > 1 ? tf('{n} étoiles', {'n': stars}) : tf('{n} étoile', {'n': stars})),
        ]),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Row(children: [
            Art(universe.mascot, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                EpisodeLabel(index: episode, count: words.story.length),
                Text(words.story[episode], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink, height: 1.2)),
              ]),
            ),
          ]),
        ),
        if (newSticker != null) ...[
          const SizedBox(height: 16),
          Text(t('Nouvel autocollant !'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.3, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, s, child) => Transform.scale(scale: s, child: child),
            child: Art(newSticker!, size: 120, label: t('Nouvel autocollant')),
          ),
        ],
      ]);
}

/// Dit où en est la journée après une activité : pause si ce domaine est fini, fin de journée si tout l'est.
Future<void> sayDayStatus(AppState app, String theme, [Speech? speech]) async {
  final plan = app.dayPlan();
  if (!plan.items.any((i) => i.theme == theme) || !plan.item(theme).finished) return;
  final k = plan.finished ? 'journee_finie' : 'pause';
  await (speech?.say ?? app.voice.say)(app.common.text(k), id: 'commun.$k');
}

/// Carte de fin d'une activité (ADR 0018) : ce qu'on a gagné ([child]), puis la suite de la journée. Domaine pas
/// encore fini : « Continuer » (une nouvelle série de questions, pas les mêmes : flèche vers l'avant, pas une flèche
/// qui tourne, qui ferait croire qu'on rejoue la série) ou Accueil. Fini : une pause pour bouger, puis l'accueil propose l'activité suivante.
/// Journée finie : bravo et à demain.
class DayEnd extends StatelessWidget {
  const DayEnd({super.key, required this.theme, required this.again, required this.child});
  final String theme;

  /// null : pas de « Continuer » (révision et défi du jour, une fois par jour).
  final VoidCallback? again;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final plan = app.dayPlan();
    final item = plan.items.where((i) => i.theme == theme).firstOrNull;
    final done = item?.finished ?? false;
    Widget round(IconData icon, String label, VoidCallback onTap, {bool primary = true, String? detail}) => Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 104,
            height: 104,
            child: primary
                ? FilledButton(
                    style: FilledButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero),
                    onPressed: onTap,
                    child: Icon(icon, size: 64, semanticLabel: label),
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero, side: const BorderSide(color: ink, width: 3)),
                    onPressed: onTap,
                    child: Icon(icon, size: 56, color: ink, semanticLabel: label),
                  ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink)),
          if (detail != null) Text(detail, style: const TextStyle(fontSize: 15, color: Color(0xFF4A554E))),
        ]);
    final info = <Widget>[
            PlayfulTitle(t('Bravo !'), size: 40),
            const SizedBox(height: 12),
            child,
            if (done) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFEAF5EC), borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  Art(plan.finished ? '1f3c6' : '1f938', size: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      app.common.text(plan.finished ? 'journee_finie' : 'pause'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink, height: 1.2),
                    ),
                  ),
                ]),
              ),
            ],
            if (app.videosAreRewards && app.videoCredits > 0) ...[
              const SizedBox(height: 16),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Art('1f3ac', size: 44),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    app.videoCredits > 1 ? tf('Tu as {n} vidéos à regarder !', {'n': app.videoCredits}) : t('Tu as gagné une vidéo !'),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink),
                  ),
                ),
              ]),
            ],
    ];
    final buttons = [
      if (!done && again != null) round(Icons.arrow_forward_rounded, t('Continuer'), again!, detail: t('nouvelles questions')),
      round(Icons.home_rounded, t('Accueil'), () => Navigator.of(context).pop(), primary: done || again == null),
    ];
    return EndCardLayout(info: info, buttons: buttons);
  }
}

/// La mise en page de la carte de fin. En paysage, en une colonne, elle dépassait le bas de l'écran : les noms des
/// boutons étaient coupés (revue des écrans, 2026-12-07). Écran en paysage : le message à gauche, les boutons l'un
/// sous l'autre à droite.
class EndCardLayout extends StatelessWidget {
  const EndCardLayout({super.key, required this.info, required this.buttons});
  final List<Widget> info;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final wide = isLandscape(MediaQuery.sizeOf(context));
    return Center(
      child: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          constraints: BoxConstraints(maxWidth: wide ? 960 : 640),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(28), boxShadow: cardShadow),
          child: wide
              ? Row(children: [
                  Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: info)),
                  const SizedBox(width: 32),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(height: 20), b],
                  ]),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  ...info,
                  const SizedBox(height: 24),
                  Wrap(spacing: 32, runSpacing: 16, alignment: WrapAlignment.center, children: buttons),
                ]),
        ),
      ),
    );
  }
}

/// Interrupteurs « Voix » et « Musique » (docs/design.md § 5, ADR 0025) : ronds de 48 dp ; coupé = fond gris, icône
/// barrée et contour (pas seulement la couleur) ; état lu par le lecteur d'écran.
class SoundToggles extends StatelessWidget {
  const SoundToggles({super.key, this.onVoiceOn});
  final VoidCallback? onVoiceOn;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final music = MusicScope.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _Toggle(
        on: app.voice.voiceOn,
        label: t('Voix'),
        onIcon: Icons.record_voice_over_rounded,
        offIcon: Icons.voice_over_off_rounded,
        onChanged: (v) async {
          await app.setVoiceOn(v);
          if (v) onVoiceOn?.call();
        },
      ),
      const SizedBox(width: 6),
      _Toggle(
        on: app.voice.soundOn,
        label: t('Musique'),
        onIcon: Icons.music_note_rounded,
        offIcon: Icons.music_off_rounded,
        onChanged: (v) async {
          await app.setSoundOn(v);
          if (v) music?.resume();
        },
      ),
    ]);
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.on, required this.label, required this.onIcon, required this.offIcon, required this.onChanged});
  final bool on;
  final String label;
  final IconData onIcon, offIcon;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final u = AppScope.of(context).universe;
    return Semantics(
      toggled: on,
      button: true,
      label: on ? tf('{label}, activée', {'label': label}) : tf('{label}, coupée', {'label': label}),
      excludeSemantics: true,
      child: Tooltip(
        message: on ? tf('{label} : activée', {'label': label}) : tf('{label} : coupée', {'label': label}),
        child: Material(
          color: on ? surface : const Color(0xFFBFC7C1),
          shape: CircleBorder(side: on ? BorderSide.none : const BorderSide(color: ink, width: 2)),
          elevation: on ? 2 : 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onChanged(!on),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(on ? onIcon : offIcon, size: 28, color: on ? (u.night ? u.primary : u.onCard) : ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// La trame sonore d'une page de leçon : [resume] la relance quand l'enfant rallume la musique (si l'exercice le permet).
class MusicScope extends InheritedWidget {
  const MusicScope({super.key, required this.resume, required super.child});
  final VoidCallback resume;

  static MusicScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<MusicScope>();

  @override
  bool updateShouldNotify(MusicScope old) => false;
}

/// Pastille « Nouveau » au-dessus de l'exemple résolu : on voit qu'on découvre, pas qu'on est évalué.
/// « Suivant » : visible pendant la fin d'une réponse (bravo, dernière aide) ; il passe tout de suite à la question
/// suivante. Avant, rien ne permettait d'avancer pendant que la voix parlait (ADR 0128).
class NextButton extends StatelessWidget {
  const NextButton({super.key, required this.attempt});
  final Attempt attempt;

  @override
  Widget build(BuildContext context) {
    final on = attempt.canSkip;
    return AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: IgnorePointer(
        ignoring: !on,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: green,
            minimumSize: const Size(170, 64),
            textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 24, fontWeight: FontWeight.w700),
          ),
          onPressed: on ? attempt.skip : null,
          icon: const Icon(Icons.arrow_forward_rounded, size: 34),
          label: Text(t('Suivant')),
        ),
      ),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.title, this.label = 'Nouveau', this.icon = Icons.auto_awesome_rounded});
  final String title, label;
  final IconData icon;

  static const _style = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink, height: 1.2);

  String get text => tf('{label} : {title}', {'label': label, 'title': title});

  /// Hauteur de la pastille dans [width] (une ou deux lignes).
  static double heightFor(BuildContext context, _NewBadge b, double width) {
    final tp = TextPainter(text: TextSpan(text: b.text, style: _style), textDirection: TextDirection.ltr, maxLines: 2,
        textScaler: MediaQuery.textScalerOf(context))
      ..layout(maxWidth: (min(width, 560.0) - 54).clamp(40.0, double.infinity));
    final h = tp.height;
    tp.dispose();
    return max(36.0, h) + 12;
  }

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
        decoration: BoxDecoration(color: Brand.yellow, borderRadius: BorderRadius.circular(999), boxShadow: cardShadow),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: textOn(Brand.yellow), size: 24),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: _style),
          ),
        ]),
      );
}
