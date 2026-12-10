import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../audio/piano_sound.dart';
import '../audio/pitch.dart';
import '../content/content.dart';
import '../core/piano.dart';
import '../l10n/l10n.dart';
import '../ui/session.dart';
import '../ui/theme.dart';

/// Le piano (ADR 0082, `docs/piano.md`) : un clavier à l'écran ; l'enfant trouve une note, joue une suite, lit une note
/// sur la portée ou joue un air. L'app attend la bonne note, comme les apps de piano qui écoutent l'élève.
///
/// Selon l'âge (ADR 0066, 0090) : de 5 à 10 ans, chaque touche a sa couleur **et** son nom écrit (jamais la couleur
/// seule) ; de 11 à 14 ans, les noms seulement ; à partir de 15 ans, les noms seulement pendant le cours et la correction. En mode
/// `lire`, jamais de nom sur les touches : c'est la portée qu'on lit.
class PianoActivity extends StatefulWidget {
  const PianoActivity({super.key, required this.attempt});
  final Attempt attempt;
  @override
  State<PianoActivity> createState() => _PianoActivityState();
}

/// Couleurs douces des sept notes (do rouge… si rose), toujours avec le nom écrit dessus.
const noteColors = [
  Color(0xFFF7A1A1),
  Color(0xFFF7A1A1),
  Color(0xFFF9C38E),
  Color(0xFFF9C38E),
  Color(0xFFF6E27F),
  Color(0xFFB5E3A1),
  Color(0xFFB5E3A1),
  Color(0xFFA8D8F0),
  Color(0xFFA8D8F0),
  Color(0xFFC4B5F0),
  Color(0xFFC4B5F0),
  Color(0xFFF2B5D8),
];

class _PianoActivityState extends State<PianoActivity> {
  Attempt get a => widget.attempt;
  late final String mode = a.skill.params['mode'] as String;
  late final String cible =
      (a.skill.params['cibles'] as List)[a.question.n] as String;
  late final PianoTask task = pianoTask(mode, cible);
  int done = 0, errors = 0;
  final taps = <int>[];

  /// Staccato et legato (ADR 0117, 0118) : le juge du toucher, qui compte les notes à l'enfoncer et au relâcher.
  late final ArticulationJudge _judge = ArticulationJudge(task);
  bool get _touch => mode == 'staccato' || mode == 'legato';

  /// Ce qu'il faut changer après une note mal tenue (staccato), ou la nuance mal reconnue : écrit, jamais la couleur seule.
  String? _tip;
  String? _wrongChoice;

  /// Lecture chronométrée (ADR 0110) : le chrono part à la première note jouée et s'arrête à la dernière ; aucun temps
  /// n'est « raté », l'enfant ne se compare qu'à son record (gardé par enfant, sans aide seulement).
  late final bool chrono = a.skill.params['chrono'] == true;
  final _watch = Stopwatch();
  bool _helped = false, _beaten = false;
  int? _ms, _best, _before;
  static const _recordsKey = 'records_piano';

  int? pressed, wrong;

  /// Les touches allumées par le modèle (plusieurs pour un accord).
  Set<int> shown = const {};

  /// Les notes (indices dans la tâche) du moment en cours déjà jouées (accords, ADR 0091).
  final got = <int>{};

  /// Les notes à jouer maintenant (une seule, ou celles d'un accord) ; vide quand tout est joué.
  List<int> get _now => done < task.steps ? task.stepNotes(done) : const [];

  /// La note que le micro doit chercher : au vrai piano, un accord ou deux mains se reconnaissent à la note du haut (la
  /// mélodie), le micro n'entendant qu'une note à la fois (docs/piano.md, étapes 8 et 11).
  int? get _want => mode == 'rythme' || _now.isEmpty ? null : _now.last;
  bool _playing = false, _examplePlayed = false;
  int _demoIndex = -1;

  bool get _small => topicBand == 'petits';
  bool get _big => topicBand == 'grands';

  @override
  void initState() {
    super.initState();
    a.addListener(_changed);
    if (chrono) _loadRecord();
    // Les notes de l'exercice (et de tout le clavier montré) sont préparées dès l'ouverture : la première touche sonne
    // tout de suite.
    final lo = task.notes.reduce(min), hi = task.notes.reduce(max);
    PianoSound.prepare(lo - lo % 12 - 7, max(hi, lo - lo % 12 + 24));
    if (micWanted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleMic());
    }
    a.show('question').then((_) {
      // Un air : l'app le joue une fois avant que l'enfant essaie (comme le professeur au piano).
      // L'oreille (ADR 0096) : les notes à retrouver sonnent tout de suite.
      // Les nuances (ADR 0116) : la phrase sonne tout de suite, c'est elle qu'on écoute.
      if (!a.example && mounted && (mode == 'air' || mode == 'oreille' || mode == 'nuance')) _demo();
    });
  }

  @override
  void dispose() {
    a.removeListener(_changed);
    _mic?.cancel();
    super.dispose();
  }

  /// Écoute du vrai piano (ADR 0083) : gardée d'une question à l'autre tant que l'enfant ne l'arrête pas.
  static bool micWanted = false;
  StreamSubscription<int>? _mic;

  /// Pendant que l'app joue elle-même un son, le micro l'entendrait : on ignore ce qu'il capte jusqu'à cet instant.
  DateTime _quietUntil = DateTime(0);

  void _hush([int ms = 700]) =>
      _quietUntil = DateTime.now().add(Duration(milliseconds: ms));

  Future<void> _toggleMic() async {
    if (_mic != null) {
      await _mic!.cancel();
      micWanted = false;
      if (mounted) setState(() => _mic = null);
      return;
    }
    // Avant la fenêtre d'Android, une explication pour le parent (docs/conformite.md, section 5) ; « Non merci » : on
    // continue au clavier, sans redemander.
    if (!micWanted && mounted) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t('Écouter ton vrai piano')),
          content: Text(
            t(
              'Pour entendre les notes de ton piano, l\'appli a besoin du micro. Le son reste dans l\'appareil : il n\'est ni enregistré ni envoyé. Demande à un adulte.',
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(140, 56),
                textStyle: const TextStyle(
                  fontFamily: 'Andika',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => Navigator.pop(c, false),
              child: Text(t('Non merci')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(140, 56),
                textStyle: const TextStyle(
                  fontFamily: 'Andika',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => Navigator.pop(c, true),
              child: Text(t('Continuer')),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    if (!await PianoMicrophone.permission()) {
      micWanted = false;
      if (mounted) setState(() {});
      return;
    }
    micWanted = true;
    if (!mounted) return;
    setState(() {
      // Le micro vérifie d'abord la note attendue (plus sûr qu'une note devinée au hasard).
      _mic =
          PianoMicrophone.notes(
            expected: () => _want,
          ).listen(
            (m) {
              // Ni pendant que l'app parle ou joue (bruitage de réussite compris : a.busy), ni juste après.
              if (_playing ||
                  a.busy ||
                  a.app.voice.talking ||
                  DateTime.now().isBefore(_quietUntil)) {
                return;
              }
              _key(m, fromMic: true);
            },
            onError: (Object _) {
              if (mounted) setState(() => _mic = null);
            },
          );
    });
  }

  Future<void> _loadRecord() async {
    final raw = await a.app.store.get(_recordsKey);
    final all = raw == null ? const {} : jsonDecode(raw) as Map;
    if (mounted) setState(() => _best = _before = all[a.skill.id] as int?);
  }

  Future<void> _saveRecord(int ms) async {
    final r = chronoRecord(ms, _best, helped: _helped);
    setState(() {
      _ms = ms;
      _beaten = r.beaten;
      _best = r.best;
    });
    if (!r.beaten) return;
    final raw = await a.app.store.get(_recordsKey);
    final all = raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    all[a.skill.id] = ms;
    await a.app.store.set(_recordsKey, jsonEncode(all));
  }

  void _changed() {
    // Après une démonstration, le temps n'entre plus au record.
    if (a.demonstrate) _helped = true;
    if (a.example && a.exampleDone && !_examplePlayed) {
      _examplePlayed = true;
      _demo();
    }
    if (a.demonstrate && !_playing) _demo();
    setState(() {});
  }

  /// L'app joue ce qu'il faut jouer, touche après touche, en l'allumant.
  Future<void> _demo() async {
    if (_playing) return;
    _playing = true;
    try {
      for (var g = 0; g < task.steps; g++) {
        if (!mounted) return;
        final ms = task.stepNotes(g);
        // Le silence après la note compte dans l'attente (ADR 0097).
        final beat = task.gapAfter(task.groups.indexOf(g));
        // À l'oreille, les touches ne s'allument que pendant le cours et la correction : sinon la réponse se voit.
        final see = mode != 'oreille' || a.demonstrate || a.solved || a.example;
        setState(() {
          shown = see ? ms.toSet() : const {};
          _demoIndex = see ? g : -1;
        });
        // La note liée à celle d'avant tient sans être rejouée (ADR 0115).
        if (!task.ties.contains(g - 1)) {
          final i = task.groups.indexOf(g);
          for (final m in ms) {
            // La nuance (ADR 0116) ; staccato (ADR 0117) : la note piquée s'éteint vite, l'autre tient presque tout le temps.
            PianoSound.play(
              m,
              a.speech.playWav,
              gain: task.gainOf(i),
              // Legato (ADR 0118) : la note liée tient un peu après le départ de la suivante, sans silence.
              ms: _touch
                  ? (task.staccato.contains(i)
                        ? 140
                        : (beat * 480).round() + (task.slurs.contains(i) ? 60 : -40))
                  : null,
            );
          }
        }
        _hush((beat * 480).round() + 700);
        await Future<void>.delayed(
          Duration(milliseconds: (beat * 480).round()),
        );
      }
    } finally {
      _playing = false;
      if (mounted) setState(() => shown = const {});
    }
  }

  void _key(int m, {bool fromMic = false}) {
    // Une note venue du vrai piano ne rejoue pas de son ; sur un vrai piano, l'octave importe peu.
    if (fromMic) {
      final want = _want ?? m;
      if (m % 12 == want % 12) m = want;
    } else {
      PianoSound.play(m, a.speech.playWav);
      _hush();
    }
    setState(() => pressed = m);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted && pressed == m) setState(() => pressed = null);
    });
    if (a.busy || a.finished || _playing || a.example && !a.exampleDone) return;
    if (chrono && !a.example && !_watch.isRunning && done == 0) _watch.start();
    if (mode == 'rythme') {
      // Rythme : n'importe quelle touche ; c'est l'écart entre les frappes qui compte.
      taps.add(DateTime.now().millisecondsSinceEpoch);
      setState(() {
        done++;
        // Une note liée ne se refrappe pas (ADR 0115) : elle passe avec celle qui la porte.
        while (done < task.notes.length && task.ties.contains(done - 1)) {
          done++;
        }
      });
      if (done == task.notes.length) {
        final ok = rhythmOk(task.tapGaps, taps);
        if (!ok) {
          setState(() {
            done = 0;
            taps.clear();
          });
        }
        a.submit(ok);
      }
      return;
    }
    // Staccato et legato à l'écran (ADR 0117, 0118) : le juge décide, à l'enfoncer et au relâcher.
    if (_touch && !fromMic) {
      final r = _judge.press(m, DateTime.now().millisecondsSinceEpoch);
      if (r != Touch.wrongNote) {
        _touched(r);
        return;
      }
    } else if (_touch) {
      // Au vrai piano, le micro n'entend que la note : le juge avance avec elle.
      if (task.accepts(done, m)) _judge.done = done + 1;
    }
    if (mode == 'accord') {
      final now = _now;
      // Au micro, la note du haut suffit (une seule note entendue à la fois) ; à l'écran, toutes les notes du moment,
      // ensemble ou l'une après l'autre.
      if (fromMic && now.isNotEmpty && m == now.last) {
        _nextStep();
        return;
      }
      if (now.contains(m)) {
        final i = [
          for (var j = 0; j < task.notes.length; j++) j,
        ].firstWhere((j) => task.groups[j] == done && task.notes[j] == m);
        setState(() {
          got.add(i);
          wrong = null;
        });
        if (got.length == now.length) _nextStep();
        return;
      }
    } else if (task.accepts(done, m)) {
      _nextStep();
      return;
    }
    setState(() => wrong = m);
    if (mode == 'trouver' || mode == 'lire') {
      a.submit(false);
      return;
    }
    _mistake();
  }

  /// La touche relâchée (staccato, ADR 0117) : comme sous l'étouffoir, le son s'arrête ; une note piquée se relâche vite,
  /// une note sans point se tient.
  void _keyUp(int m) {
    PianoSound.stop(m);
    if (a.busy || a.finished || _playing || a.example && !a.exampleDone || done >= task.notes.length) return;
    _touched(_judge.release(m, DateTime.now().millisecondsSinceEpoch));
  }

  /// Ce que dit le juge : une note de plus, rien, ou une phrase écrite qui dit quoi changer (jamais la couleur seule).
  void _touched(Touch r) {
    switch (r) {
      case Touch.wait || Touch.wrongNote:
        return;
      case Touch.next:
        setState(() => _tip = null);
        while (done < _judge.done) {
          _nextStep();
        }
        return;
      case Touch.gap:
        setState(() {
          done = _judge.done;
          _tip = t('Sous la liaison, pas de silence : enfonce la note suivante avant de lâcher celle-ci.');
        });
      case Touch.tooLong:
        setState(() => _tip = t('Le point veut dire : pique la note, relâche tout de suite.'));
      case Touch.tooShort:
        setState(() => _tip = t('Pas de point : garde le doigt sur la touche un peu plus longtemps.'));
    }
    _mistake();
  }

  /// Une nuance choisie (ADR 0116) : le bon signe, ou une deuxième écoute.
  void _choose(String sign) {
    if (a.busy || a.finished || a.example && !a.exampleDone) return;
    final ok = sign == task.nuance;
    setState(() => _wrongChoice = ok ? null : sign);
    a.submit(ok);
  }

  void _mistake() {
    // Une suite ou un air : on garde ce qui est joué juste ; à la troisième erreur, on recommence avec de l'aide.
    errors++;
    if (errors >= 3) {
      a.submit(false);
      _watch
        ..stop()
        ..reset();
      _helped = true;
      _judge.reset();
      setState(() {
        done = 0;
        errors = 0;
        got.clear();
      });
    }
  }

  void _nextStep() {
    setState(() {
      done++;
      got.clear();
      wrong = null;
    });
    if (done == task.steps) {
      if (chrono && _watch.isRunning) {
        _watch.stop();
        _saveRecord(_watch.elapsedMilliseconds);
      }
      a.submit(true);
    }
  }

  /// Sous la partition chronométrée : avant, d'où part le chrono ; après, le temps et le record (une icône et des mots,
  /// jamais la couleur seule).
  Widget _chronoBar(bool english, bool landscape) {
    final style = TextStyle(fontFamily: 'Andika', fontSize: landscape ? 16 : 20, fontWeight: FontWeight.w700, color: ink);
    final String text;
    IconData icon = Icons.timer_outlined;
    if (_ms != null) {
      final time = tf('{n} notes en {t}', {'n': task.notes.length, 't': chronoText(_ms!, english: english)});
      if (_beaten && _before != null) {
        icon = Icons.emoji_events_rounded;
        text = '$time · ${t('Nouveau record !')}';
      } else if (_beaten) {
        text = '$time · ${t('Ton premier record !')}';
        icon = Icons.emoji_events_rounded;
      } else {
        text = '$time · ${tf('Ton record : {t}', {'t': chronoText(_best!, english: english)})}';
      }
    } else if (_watch.isRunning) {
      text = t('Le chrono tourne : lis tranquillement, sans te presser.');
    } else {
      text = _best == null
          ? t('Le chrono part à ta première note.')
          : tf('Le chrono part à ta première note. Ton record : {t}', {'t': chronoText(_best!, english: english)});
    }
    return Semantics(
      liveRegion: _ms != null,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF8A938D)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: landscape ? 24 : 30, color: ink),
            const SizedBox(width: 8),
            Flexible(child: Text(text, style: style, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final english = appLang == 'en';
    final reveal = a.demonstrate || a.solved || a.example;
    // Lire et trouver : c'est la portée ou les touches noires qu'on regarde, pas un nom écrit (sinon la réponse est
    // donnée) ; les noms reviennent pendant le cours et la correction.
    // Lecture (ADR 0109) : des notes à la suite sur la partition, sans leur nom, comme « lire » mais plusieurs.
    final reading = mode == 'lire' || mode == 'lecture';
    final hint = reading || mode == 'trouver';
    final names = hint ? reveal && !reading : (!_big || reveal);
    return LayoutBuilder(
      builder: (_, k) {
        final wide = k.maxWidth >= 600;
        // L'écran (pas la zone de l'exercice, presque carrée quand la bulle est à côté) : vu sur la Pad 7.
        final screen = MediaQuery.sizeOf(context);
        final landscape = screen.width > screen.height;
        // Trouver une note : le clavier ne commence pas toujours au même endroit (question.b), la note est à chercher.
        // Ailleurs, il part du do sous la note la plus grave (do3 pour la main gauche, do4 pour la droite) et va au moins
        // jusqu'à la plus aiguë.
        final lowest = task.notes.reduce(min), highest = task.notes.reduce(max);
        // Une leçon en clé de fa (gamme de la main gauche, ADR 0092) reste sur une portée, do4 sur une ligne en plus.
        final grand = task.grandStaff && a.skill.params['cle'] != 'fa';
        final low = mode == 'trouver'
            ? const [60, 53, 57][a.question.b % 3] + (lowest ~/ 12 - 5) * 12
            : lowest - lowest % 12;
        final whites = mode == 'trouver' && wide ? 14 : 8;
        var high = low;
        for (var n = 1; n < whites || high < highest;) {
          high++;
          if (!isBlack(high)) n++;
        }
        while (isBlack(high)) {
          high++;
        }
        Widget top() => mode == 'oreille'
            ? _EarCard(
                count: task.notes.length,
                done: a.solved ? task.notes.length : done,
                names: [
                  for (final m in task.notes) task.nameOf(m, english: english),
                ],
                reveal: reveal,
              )
            : mode == 'lire'
            ? Semantics(
                image: true,
                label: a.skill.params['cle'] == 'fa'
                    ? t('Une note sur la portée, en clé de fa')
                    : t('Une note sur la portée, en clé de sol'),
                // Sur une carte blanche : les lignes du cahier ne doivent pas se mêler à la portée (vu sur l'émulateur).
                child: Container(
                  width: min(k.maxWidth, 420),
                  height: 190,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF8A938D)),
                  ),
                  child: CustomPaint(
                    painter: StaffPainter(
                      task.notes.first,
                      bass: a.skill.params['cle'] == 'fa',
                    ),
                  ),
                ),
              )
            : mode == 'trouver'
            ? _NoteChip(
                label: task.nameOf(task.notes.first, english: english),
                color: _small
                    ? noteColors[task.notes.first % 12]
                    : Colors.white,
                state: a.finished ? _ChipState.done : _ChipState.now,
                big: true,
              )
            : // La partition, le nom sous chaque note (ADR 0084) : à 15 ans et plus, les noms seulement pendant le cours et
              // la correction (on apprend à lire).
              Semantics(
                image: true,
                label: t('La partition à jouer'),
                child: Container(
                  width: double.infinity,
                  // Deux portées : plus haut, pour que chaque portée reste lisible.
                  height: grand
                      ? (landscape
                            ? (k.maxHeight * 0.48).clamp(170.0, 270.0)
                            : 290)
                      : (landscape
                            ? (k.maxHeight * 0.36).clamp(130.0, 210.0)
                            : 210),
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF8A938D)),
                  ),
                  child: CustomPaint(
                    painter: ScorePainter(
                      notes: task.notes,
                      beats: task.beats,
                      groups: task.groups,
                      got: got,
                      grand: grand,
                      // Les nuances : aucune note « à jouer » (pas de flèche), seule la note que joue le modèle s'allume.
                      done: mode == 'nuance' ? -1 : done,
                      bass:
                          a.skill.params['cle'] == 'fa' ||
                          task.notes.reduce(max) < 60,
                      rhythmOnly: mode == 'rythme',
                      rests: task.rests,
                      meter: task.meter,
                      bars: task.bars,
                      measureRests: task.measureRests,
                      ties: task.ties,
                      staccato: task.staccato,
                      slurs: task.slurs,
                      // La nuance s'écrit sous la portée une fois trouvée (avant, c'est elle qu'on cherche).
                      nuance: mode == 'nuance' && reveal ? task.nuance : null,
                      nuanceZone: mode == 'nuance',
                      measureRestLabel: mode == 'rythme' ? (english ? restNames[4.0]!.$2 : restNames[4.0]!.$1) : '',
                      restLabels: mode == 'rythme'
                          ? {
                              for (final e in task.rests.entries)
                                e.key: english
                                    ? restNames[e.value]?.$2 ?? ''
                                    : restNames[e.value]?.$1 ?? '',
                            }
                          : const {},
                      // Le doigté au-dessus de la portée (ADR 0092) : 1 = pouce.
                      fingering: task.fingers != null,
                      flats: task.flats,
                      // Le doigté au-dessus de la portée, ou le « 3 » des triolets (ADR 0114).
                      above: mode == 'rythme'
                          ? tripletMarks(task.beats)
                          : [
                              for (final f in task.fingers ?? const <int?>[])
                                f?.toString(),
                            ],
                      wrong: wrong != null,
                      lit: shown.isEmpty ? -1 : _demoIndex,
                      finished: a.solved,
                      // Les nuances : pas de noms sous les notes, la place est pour le signe.
                      labels: mode == 'nuance'
                          ? null
                          : mode == 'rythme'
                          ? rhythmLabels(task.beats, english: english)
                          : ((mode == 'lecture' ? reveal : !_big || reveal)
                                ? [
                                    // Un accord : ses notes écrites ensemble sous la première (« do-mi-sol »).
                                    for (final (i, m) in task.notes.indexed)
                                      mode != 'accord'
                                          ? task.nameOf(m, english: english)
                                          : task.groups.indexOf(task.groups[i]) == i
                                          ? [
                                              for (final n in task.stepNotes(task.groups[i]))
                                                task.nameOf(n, english: english),
                                            ].join('-')
                                          : '',
                                  ]
                                : null),
                      labelColors: _small && mode != 'rythme' && (mode != 'lecture' || reveal)
                          ? [for (final m in task.notes) noteColors[m % 12]]
                          : null,
                    ),
                  ),
                ),
              );
        List<Widget> actions() => [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: landscape
                  ? const Size(150, 52)
                  : const Size(220, 64),
              textStyle: TextStyle(
                fontFamily: 'Andika',
                fontSize: landscape ? 16 : 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _playing ? null : _demo,
            icon: const Icon(Icons.hearing_rounded, size: 32),
            label: Text(t('Écouter le modèle')),
          ),
          // Le vrai piano : l'app écoute au micro et avance quand la bonne note sonne (jamais enregistré ni envoyé).
          // Pas pour les nuances : on y répond avec les boutons.
          if (mode != 'nuance')
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: landscape
                  ? const Size(150, 52)
                  : const Size(220, 56),
              backgroundColor: _mic != null
                  ? const Color(0xFFE3F2E1)
                  : Colors.white,
              textStyle: TextStyle(
                fontFamily: 'Andika',
                fontSize: landscape ? 16 : 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _toggleMic,
            icon: Icon(
              _mic != null ? Icons.mic_rounded : Icons.piano_rounded,
              size: 28,
            ),
            label: Text(
              _mic != null
                  ? t('J\'écoute ton piano… (arrêter)')
                  : t('Jouer sur mon vrai piano'),
            ),
          ),
        ];
        return PlayScroll(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // En paysage, les deux boutons à droite de la partition : en dessous, ils sortaient de l'écran (vu sur la Pad 7).
              if (landscape)
                Row(
                  children: [
                    Expanded(child: chrono ? Column(children: [top(), _chronoBar(english, landscape)]) : top()),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final w in actions())
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: w,
                          ),
                      ],
                    ),
                  ],
                )
              else ...[
                top(),
                if (chrono) _chronoBar(english, landscape),
              ],
              SizedBox(height: landscape ? 10 : 20),
              if (mode == 'nuance')
                _NuanceChoices(
                  choices: nuanceChoices(task.nuance!),
                  english: english,
                  wrong: _wrongChoice,
                  right: a.solved ? task.nuance : null,
                  landscape: landscape,
                  onChoose: _choose,
                )
              else ...[
              if (_tip != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: ink, size: 28),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _tip!,
                          style: TextStyle(fontFamily: 'Andika', fontSize: landscape ? 16 : 20, fontWeight: FontWeight.w700, color: ink),
                        ),
                      ),
                    ],
                  ),
                ),
              PianoKeyboard(
                low: low,
                high: high,
                names: names,
                colors: _small && (!hint || reveal && !reading),
                english: english,
                lit: {...shown, ?pressed, for (final i in got) task.notes[i]},
                wrong: wrong,
                onKey: _key,
                onKeyUp: _touch ? _keyUp : null,
                // En paysage, un clavier plus petit mais lisible, sur toute la largeur (demande d'Antsa).
                height: landscape
                    ? (k.maxHeight * 0.34).clamp(110.0, 190.0)
                    : min(220, max(160, k.maxWidth * 0.3)),
              ),
              ],
              if (!landscape) ...[
                const SizedBox(height: 16),
                // Côte à côte : l'un sous l'autre, le second passait sous « J'ai compris » sur la tablette.
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: actions(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// L'oreille (ADR 0096) : une case par note à retrouver, « ? » tant qu'elle n'est pas jouée, son nom et une coche ensuite
/// (jamais la couleur seule).
class _EarCard extends StatelessWidget {
  const _EarCard({
    required this.count,
    required this.done,
    required this.names,
    required this.reveal,
  });
  final int count, done;
  final List<String> names;
  final bool reveal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tf('Note {n} sur {total} à retrouver à l\'oreille', {
      'n': min(done + 1, count),
      'total': count,
    }),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF8A938D)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.hearing_rounded, size: 44, color: ink),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                _NoteChip(
                  label: i < done || reveal ? names[i] : '?',
                  color: Colors.white,
                  state: i < done ? _ChipState.done : _ChipState.now,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

enum _ChipState { done, now }

class _NoteChip extends StatelessWidget {
  const _NoteChip({
    required this.label,
    required this.color,
    required this.state,
    this.big = false,
  });
  final String label;
  final Color color;
  final _ChipState state;
  final bool big;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    constraints: BoxConstraints(
      minWidth: big ? 140 : 56,
      minHeight: big ? 96 : 56,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: state == _ChipState.now ? ink : const Color(0xFF8A938D),
        width: state == _ChipState.now ? 4 : 1.5,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (state == _ChipState.done)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Icon(Icons.check_rounded, color: ink, size: 26),
          ),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Andika',
            fontSize: big ? 48 : 24,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
      ],
    ),
  );
}

/// Clavier de piano de [low] à [high] (notes MIDI ; [low] et [high] blanches). Touches noires par-dessus, comme un vrai.
class PianoKeyboard extends StatelessWidget {
  const PianoKeyboard({
    super.key,
    required this.low,
    required this.high,
    required this.onKey,
    this.onKeyUp,
    this.names = true,
    this.colors = false,
    this.english = false,
    this.lit = const {},
    this.guide = const {},
    this.wrong,
    this.height = 220,
  });
  final int low, high;
  final ValueChanged<int> onKey;

  /// La touche relâchée (staccato, ADR 0117) : on mesure combien de temps elle a été tenue.
  final ValueChanged<int>? onKeyUp;
  final bool names, colors, english;
  final Set<int> lit;

  /// Touches à jouer maintenant, montrées en bleu doux (le guide des apps de piano) ; le nom reste écrit.
  final Set<int> guide;
  final int? wrong;
  final double height;

  @override
  Widget build(BuildContext context) {
    final whites = [
      for (var m = low; m <= high; m++)
        if (!isBlack(m)) m,
    ];
    return LayoutBuilder(
      builder: (_, k) {
        final w = k.maxWidth / whites.length;
        Color fill(int m, Color base) => m == wrong
            ? const Color(0xFFE57373)
            : (lit.contains(m)
                  ? const Color(0xFFFFD54F)
                  : (guide.contains(m)
                        ? (isBlack(m)
                              ? const Color(0xFF1E4E8C)
                              : const Color(0xFFBBDEFB))
                        : base));
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              for (final (i, m) in whites.indexed)
                Positioned(
                  left: i * w,
                  top: 0,
                  width: w,
                  height: height,
                  child: _Key(
                    semantics: noteName(m, english: english),
                    color: fill(m, colors ? noteColors[m % 12] : Colors.white),
                    border: const Color(0xFF3A3F3C),
                    label: names ? noteName(m, english: english) : null,
                    labelColor: ink,
                    radius: 8,
                    onTap: () => onKey(m),
                    onUp: onKeyUp == null ? null : () => onKeyUp!(m),
                  ),
                ),
              for (final (i, m) in whites.indexed)
                if (m + 1 <= high && isBlack(m + 1))
                  Positioned(
                    left: (i + 1) * w - w * 0.3,
                    top: 0,
                    width: w * 0.6,
                    height: height * 0.6,
                    child: _Key(
                      semantics: noteName(m + 1, english: english),
                      color: fill(m + 1, const Color(0xFF1E2320)),
                      border: Colors.black,
                      radius: 5,
                      onTap: () => onKey(m + 1),
                      onUp: onKeyUp == null ? null : () => onKeyUp!(m + 1),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.semantics,
    required this.color,
    required this.border,
    required this.radius,
    required this.onTap,
    this.onUp,
    this.label,
    this.labelColor,
  });
  final String semantics;
  final Color color, border;
  final double radius;
  final VoidCallback onTap;
  final VoidCallback? onUp;
  final String? label;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantics,
    // Le relâcher brut (pas un geste) : il arrive même si le doigt a glissé ou si le défilement a pris la main.
    child: Listener(
      onPointerUp: onUp == null ? null : (_) => onUp!(),
      onPointerCancel: onUp == null ? null : (_) => onUp!(),
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Au toucher (pas au relâcher) : le son part tout de suite, comme une vraie touche.
      onTapDown: (_) => onTap(),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1),
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
        ),
        child: label == null
            ? null
            : ExcludeSemantics(
                child: FittedBox(
                  child: Text(
                    label!,
                    style: TextStyle(
                      fontFamily: 'Andika',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
      ),
    ),
    ),
  );
}

/// Portée en clé de sol avec une note (une noire). La clé est dessinée par l'app, simplifiée.
class StaffPainter extends CustomPainter {
  StaffPainter(this.midi, {this.bass = false});
  final int midi;

  /// Clé de fa (main gauche) au lieu de la clé de sol.
  final bool bass;

  @override
  void paint(Canvas c, Size size) {
    final gap = size.height / 10; // interligne
    final bottom = size.height / 2 + 2 * gap; // ligne du bas (mi4)
    final line = Paint()
      ..color = ink
      ..strokeWidth = 2;
    for (var i = 0; i < 5; i++) {
      c.drawLine(
        Offset(0, bottom - i * gap),
        Offset(size.width, bottom - i * gap),
        line,
      );
    }
    bass
        ? drawBassClef(c, Offset(gap * 1.4, bottom - 3 * gap), gap)
        : drawTrebleClef(c, Offset(gap * 1.6, bottom - gap), gap);
    final step = bass ? bassStep(midi) : trebleStep(midi);
    final x = size.width * 0.62;
    final y = bottom - step * gap / 2;
    // Lignes supplémentaires (do4 en dessous, la5 au-dessus…).
    for (var s = -2; s >= step; s -= 2) {
      c.drawLine(
        Offset(x - gap * 1.1, bottom - s * gap / 2),
        Offset(x + gap * 1.1, bottom - s * gap / 2),
        line,
      );
    }
    for (var s = 10; s <= step; s += 2) {
      c.drawLine(
        Offset(x - gap * 1.1, bottom - s * gap / 2),
        Offset(x + gap * 1.1, bottom - s * gap / 2),
        line,
      );
    }
    c.save();
    c.translate(x, y);
    c.rotate(-0.35);
    c.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: gap * 1.45,
        height: gap * 0.98,
      ),
      Paint()..color = ink,
    );
    c.restore();
    // Hampe : vers le haut sous la 3e ligne, vers le bas au-dessus.
    final up = step < 4;
    final sx = up ? x + gap * 0.66 : x - gap * 0.66;
    c.drawLine(
      Offset(sx, y),
      Offset(sx, up ? y - gap * 3.4 : y + gap * 3.4),
      line..strokeWidth = 2.4,
    );
    if (isBlack(midi)) {
      final tp = TextPainter(
        text: TextSpan(
          text: '♯',
          style: TextStyle(fontSize: gap * 2.2, color: ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(x - gap * 2.6, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant StaffPainter old) =>
      old.midi != midi || old.bass != bass;
}

/// Dessin d'une figure de note : tête vide (ronde, blanche) ou pleine (noire, croche), hampe sauf pour la ronde,
/// crochet pour la croche, point pour la blanche pointée et la noire pointée (ADR 0113).
class NoteFigurePainter extends CustomPainter {
  NoteFigurePainter(this.beats);
  final double beats;

  @override
  void paint(Canvas c, Size size) {
    final head = Offset(size.width * 0.4, size.height * 0.8);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final filled = beats <= 1;
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(-0.35);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 22, height: 15),
      filled ? (Paint()..color = ink) : stroke,
    );
    c.restore();
    if (beats < 4) {
      final x = head.dx + 10;
      c.drawLine(Offset(x, head.dy - 2), Offset(x, 6), stroke);
      if (beats == 0.5 || beats == tripletBeat) {
        c.drawPath(
          Path()
            ..moveTo(x, 6)
            ..quadraticBezierTo(x + 14, 16, x + 10, 32),
          stroke,
        );
      }
    }
    if (beats == 3 || beats == 1.5) {
      c.drawCircle(head + const Offset(19, 0), 3, Paint()..color = ink);
    }
  }

  @override
  bool shouldRepaint(covariant NoteFigurePainter old) => old.beats != beats;
}

/// Clé de sol simplifiée : une spirale autour de la ligne du sol, une tige et une boucle en bas.
void drawTrebleClef(Canvas c, Offset solLine, double gap) {
  final p = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = gap * 0.22
    ..strokeCap = StrokeCap.round;
  final x = solLine.dx, y = solLine.dy;
  final path = Path()
    ..moveTo(x + gap * 0.1, y + gap * 0.05)
    ..cubicTo(
      x - gap * 0.6,
      y + gap * 0.1,
      x - gap * 0.5,
      y - gap * 0.9,
      x + gap * 0.3,
      y - gap * 0.8,
    )
    ..cubicTo(
      x + gap * 1.2,
      y - gap * 0.6,
      x + gap * 1.0,
      y + gap * 1.1,
      x,
      y + gap * 1.05,
    )
    ..cubicTo(
      x - gap * 1.3,
      y + gap * 1.0,
      x - gap * 1.0,
      y - gap * 1.3,
      x + gap * 0.2,
      y - gap * 2.6,
    )
    ..cubicTo(
      x + gap * 1.0,
      y - gap * 3.4,
      x + gap * 0.9,
      y - gap * 4.4,
      x + gap * 0.4,
      y - gap * 4.2,
    )
    ..cubicTo(
      x - gap * 0.1,
      y - gap * 4.0,
      x - gap * 0.1,
      y - gap * 2.0,
      x + gap * 0.35,
      y + gap * 2.0,
    )
    ..cubicTo(
      x + gap * 0.4,
      y + gap * 2.8,
      x - gap * 0.5,
      y + gap * 2.8,
      x - gap * 0.45,
      y + gap * 2.2,
    );
  c.drawPath(path, p);
}

/// Clé de fa simplifiée : une boucle qui part de la 4e ligne (le fa) et descend, puis deux points autour de cette ligne.
void drawBassClef(Canvas c, Offset faLine, double gap) {
  final p = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = gap * 0.24
    ..strokeCap = StrokeCap.round;
  final x = faLine.dx, y = faLine.dy;
  c.drawCircle(Offset(x, y), gap * 0.28, Paint()..color = ink);
  c.drawPath(
    Path()
      ..moveTo(x, y)
      ..cubicTo(
        x - gap * 0.2,
        y - gap * 1.1,
        x + gap * 1.6,
        y - gap * 1.3,
        x + gap * 1.7,
        y - gap * 0.1,
      )
      ..cubicTo(
        x + gap * 1.8,
        y + gap * 1.4,
        x + gap * 0.6,
        y + gap * 2.6,
        x - gap * 0.4,
        y + gap * 3.0,
      ),
    p,
  );
  final dot = Paint()..color = ink;
  c.drawCircle(Offset(x + gap * 2.4, y - gap * 0.5), gap * 0.18, dot);
  c.drawCircle(Offset(x + gap * 2.4, y + gap * 0.5), gap * 0.18, dot);
}

/// Décalage d'une tête de note dans un accord (en largeurs de tête) : deux notes voisines (une seconde, fa-sol dans
/// si-ré-fa-sol) ne se recouvrent pas ; comme en gravure, l'une passe de l'autre côté de la hampe, à droite d'une hampe
/// qui monte, à gauche d'une hampe qui descend (sol 7 illisible, émulateur 2026-12-01).
double headShift(List<double> chord, double step, bool up) {
  final s = [...chord]..sort((a, b) => up ? a.compareTo(b) : b.compareTo(a));
  var prevShifted = false;
  for (var k = 0; k < s.length; k++) {
    final shifted = k > 0 && !prevShifted && (s[k] - s[k - 1]).abs() == 1;
    if (s[k] == step) return shifted ? (up ? 1 : -1) : 0;
    prevShifted = shifted;
  }
  return 0;
}

/// Défilement de la partition : la note en cours vers le tiers de la largeur, jamais plus à gauche que la première, ni
/// si près de la clé que son ♯ ou son ♭ passe dessous (fa♯ caché en mi mineur, partition étroite en paysage, émulateur
/// 2026-12-01).
double scoreScroll(
  List<double> xs,
  int current,
  double total,
  double width,
  double clefW,
  double gap,
) {
  if (total <= width) return 0;
  final at = [width * 0.35, xs[0], clefW + gap * 2.9].reduce(max);
  return (xs[current] - at).clamp(0.0, max(0.0, total - width + gap));
}

/// La partition d'un exercice (ADR 0084, demande d'Antsa du 2026-11-29 : « directement en partition avec la note en
/// dessous ») : portée, clé, notes avec leur vraie durée, nom écrit sous chaque note ; la note à jouer est entourée et
/// montrée par une flèche, les notes jouées deviennent vertes (et cochées), une erreur rouge. La portée défile pour
/// garder la note à jouer en vue. [rhythmOnly] : une seule ligne (rythme frappé, la hauteur ne compte pas).
class ScorePainter extends CustomPainter {
  ScorePainter({
    required this.notes,
    required this.beats,
    required this.done,
    this.groups,
    this.got = const {},
    this.bass = false,
    this.grand = false,
    this.labels,
    this.labelColors,
    this.wrong = false,
    this.lit = -1,
    this.rhythmOnly = false,
    this.finished = false,
    this.above,
    this.fingering = false,
    this.flats = const {},
    this.rests = const {},
    this.restLabels = const {},
    this.meter,
    this.bars = const {},
    this.measureRests = const {},
    this.measureRestLabel = '',
    this.ties = const {},
    this.staccato = const {},
    this.slurs = const {},
    this.nuance,
    this.nuanceZone = false,
  });

  /// Garde sous la portée la bande de la nuance, même avant qu'elle s'écrive : la portée ne bouge pas.
  final bool nuanceZone;

  /// Les notes piquées (ADR 0117) : un point du côté opposé à la hampe.
  final Set<int> staccato;

  /// Les liaisons d'expression (ADR 0118) : un arc du côté des têtes (sous les notes quand les hampes montent).
  final Set<int> slurs;

  /// La nuance (ADR 0116), écrite sous la portée : p ou f sous la première note, ou le soufflet de la première à la
  /// dernière.
  final String? nuance;

  /// Les liaisons (ADR 0115) : un arc au-dessus, de la note [i] à la suivante.
  final Set<int> ties;

  /// La pause d'une mesure entière (ADR 0111) : après la note [i] et sa barre, une mesure vide avec la pause au milieu,
  /// puis une barre ; [measureRestLabel] écrit dessous.
  final Map<int, double> measureRests;
  final String measureRestLabel;

  /// Les silences (ADR 0097) : après la note [i], un silence de [rests][i] temps (soupir 1, demi-pause 2), écrit à sa
  /// place avec son nom dessous ([restLabels]).
  final Map<int, double> rests;
  final Map<int, String> restLabels;

  /// La mesure (ADR 0098) : le chiffrage [meter]/4 écrit au début, et une barre de mesure après chaque note de [bars].
  final int? meter;
  final Set<int> bars;

  /// Touches noires écrites en bémol (ADR 0093) : à la place de la note d'au-dessus, avec ♭.
  final Set<int> flats;

  /// [above] porte un doigté (ADR 0092) : la portée descend pour laisser, au-dessus de la note la plus haute, la place
  /// du chiffre (le do4 au-dessus de la clé de fa passait sous le « 1 », émulateur 2026-11-30).
  final bool fingering;

  /// Texte au-dessus de certaines notes (le nom de l'accord quand il change), null ailleurs.
  final List<String?>? above;
  final List<int> notes;
  final List<double> beats;

  /// Le moment de chaque note (ADR 0091) : les notes d'un même moment sont l'une au-dessus de l'autre. Null : une note
  /// par moment. [done] et [lit] comptent les moments.
  final List<int>? groups;

  /// Les notes (indices) du moment en cours déjà jouées.
  final Set<int> got;
  final int done, lit;

  /// [grand] : deux portées, clé de sol au-dessus (do4 et plus haut), clé de fa en dessous.
  final bool bass, grand, wrong, rhythmOnly, finished;

  /// Le nom sous chaque note ; une chaîne vide : rien (les autres notes d'un accord, nommé sous sa première note).
  final List<String>? labels;
  final List<Color>? labelColors;

  static const green = Color(0xFF2E7D32),
      blue = Color(0xFF1565C0),
      red = Color(0xFFC62828);

  int _g(int i) => groups?[i] ?? i;

  @override
  void paint(Canvas c, Size size) {
    // Les nuances (ADR 0116) prennent la bande des noms, sous la portée.
    final labelZone = labels == null && !nuanceZone ? 0.0 : min(46.0, size.height * 0.26);
    final area = size.height - labelZone;
    // Une portée : 9 interlignes de haut ; deux portées : 3 au-dessus, 4 + 4 d'écart + 4, 2 en dessous.
    int stepOf(int m) {
      if (rhythmOnly) return 4;
      // Un bémol prend la place de la blanche d'au-dessus (si♭ sur la ligne du si), un dièse celle d'en dessous.
      final w = flats.contains(m) ? m + 1 : m;
      return grand ? (m < 60 ? bassStep(w) : trebleStep(w)) : (bass ? bassStep(w) : trebleStep(w));
    }
    // Doigté sur une portée : en interlignes, la note la plus haute + le chiffre au-dessus, la plus basse en dessous.
    final fit = fingering && !grand && notes.isNotEmpty;
    final hi = fit ? max(8, notes.map(stepOf).reduce(max)) / 2 + 1.0 : 0.0;
    final up = hi + 1.9, down = fit ? -min(0, notes.map(stepOf).reduce(min)) / 2 + 1.5 : 0.0;
    final gap = grand
        ? min(area / 17, 18.0)
        : (fit ? min(area / (up + down), 22.0) : min(area / 9, 22.0));
    final topBottom = grand ? 7 * gap : (fit ? up * gap : area / 2 + 2 * gap);
    final lowBottom = 15 * gap;
    final line = Paint()
      ..color = ink
      ..strokeWidth = 1.6;
    double staffOf(int m) => grand && m < 60 ? lowBottom : topBottom;
    TextPainter label(int i, bool isDone) => TextPainter(
      text: TextSpan(
        text: isDone ? '${labels![i]} ✓' : labels![i],
        style: TextStyle(
          fontFamily: 'Andika',
          fontSize: min(22, labelZone * 0.5),
          fontWeight: FontWeight.w700,
          color: isDone ? green : ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Positions : chaque moment prend une place selon sa durée, jamais trop serrée pour son nom.
    final clefW = gap * 4.2;
    final steps = notes.isEmpty ? 0 : _g(notes.length - 1) + 1;
    final xs = <double>[];
    final restAt = <(int, double, double)>[];
    // Un dièse ou un bémol devant la première note : de la place, sinon la clé le cache (si♭ au début, émulateur).
    final sharpFirst = !rhythmOnly && notes.isNotEmpty && [
      for (final (i, m) in notes.indexed)
        if (_g(i) == 0) m,
    ].any(isBlack);
    var x = clefW + gap * (sharpFirst ? 2.9 : 1.5);
    final firsts = [
      for (var g = 0; g < steps; g++)
        [for (var i = 0; i < notes.length; i++) i].firstWhere((i) => _g(i) == g),
    ];
    // La moitié de la largeur du nom écrit sous un moment (0 sans nom).
    double half(int g) => g >= steps || labels == null || labels![firsts[g]].isEmpty
        ? 0
        : label(firsts[g], true).width / 2;
    double restHalf(int i) {
      final name = rests[i] == null ? '' : restLabels[i] ?? '';
      return name.isEmpty ? 0 : _text(name, labelZone).width / 2;
    }
    if (steps > 0 && half(0) > 0) x = max(x, clefW + half(0) + 12);
    final barXs = <(int, double)>[], measureXs = <int, double>{};
    final (stepXs, restXs, end) = scoreLayout(
      start: x,
      widths: [for (final i in firsts) max(gap * 3.4, beats[i] * gap * 2.4)],
      halves: [for (var g = 0; g < steps; g++) half(g)],
      rests: {
        for (var g = 0; g < steps; g++)
          if (rests[firsts[g]] case final r?)
            g: (max(gap * 3.4, r * gap * 2.4), restHalf(firsts[g])),
      },
      bars: {for (var g = 0; g < steps; g++) if (bars.contains(firsts[g])) g},
      barWidth: gap * 3,
      measures: {
        for (var g = 0; g < steps; g++)
          if (measureRests.containsKey(firsts[g]))
            g: (gap * 6, labels != null && measureRestLabel.isNotEmpty ? _text(measureRestLabel, labelZone).width / 2 : 0.0),
      },
      barsOut: barXs,
      measuresOut: measureXs,
    );
    xs.addAll(stepXs);
    for (final MapEntry(key: g, value: rx) in restXs.entries) {
      restAt.add((firsts[g], rx, rests[firsts[g]]!));
    }
    x = end;
    final total = x;
    final current = max(0, min(done, steps - 1));
    final scroll = scoreScroll(xs, current, total, size.width, clefW, gap);
    // Portée(s) (ou ligne de rythme) et clé restent fixes ; les notes défilent dessous.
    if (rhythmOnly) {
      c.drawLine(
        Offset(0, topBottom - 2 * gap),
        Offset(size.width, topBottom - 2 * gap),
        line,
      );
    } else {
      for (final bottom in [topBottom, if (grand) lowBottom]) {
        for (var i = 0; i < 5; i++) {
          c.drawLine(
            Offset(0, bottom - i * gap),
            Offset(size.width, bottom - i * gap),
            line,
          );
        }
      }
      if (grand) {
        // Le trait qui relie les deux portées : on les lit ensemble.
        c.drawLine(
          Offset(1, topBottom - 4 * gap),
          Offset(1, lowBottom),
          line..strokeWidth = 2.4,
        );
        line.strokeWidth = 1.6;
      }
    }
    // Les hampes d'un accord : une seule par moment et par portée, de la note la plus éloignée au-delà de la plus proche.
    final stems = <(int, double), List<double>>{};
    for (final (i, m) in notes.indexed) {
      stems.putIfAbsent((_g(i), staffOf(m)), () => []).add(stepOf(m).toDouble());
    }
    c.save();
    c.clipRect(Rect.fromLTWH(clefW, 0, size.width - clefW, size.height));
    c.translate(-scroll, 0);
    final arrowed = <int>{};
    for (final (i, m) in notes.indexed) {
      final g = _g(i);
      final bottom = staffOf(m);
      final step = stepOf(m);
      final nx = xs[g], y = bottom - step * gap / 2;
      final chord = stems[(g, bottom)]!;
      final lowStep = chord.reduce(min), highStep = chord.reduce(max);
      final up = (lowStep + highStep) / 2 < 4;
      final hx = nx + headShift(chord, step.toDouble(), up) * gap * 1.28;
      final isDone = g < done || finished || got.contains(i);
      final isNow = g == done && !finished;
      final color = isNow && wrong && !isDone
          ? red
          : (isDone ? green : (isNow || g == lit ? blue : ink));
      // La liaison (ADR 0115) : un arc au-dessus des têtes, de la note d'avant à celle-ci, à travers la barre s'il y en a.
      if (ties.contains(i - 1) && i > 0) {
        final px = xs[_g(i - 1)];
        c.drawPath(
          Path()
            ..moveTo(px + gap * 0.5, y - gap * 0.9)
            ..quadraticBezierTo((px + nx) / 2, y - gap * 2.6, nx - gap * 0.5, y - gap * 0.9),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(2.0, gap * 0.16)
            ..strokeCap = StrokeCap.round,
        );
      }
      if (isNow || g == lit) {
        c.drawCircle(
          Offset(nx, y),
          gap * 1.35,
          Paint()..color = (wrong ? red : blue).withValues(alpha: 0.16),
        );
        // Flèche au-dessus de la portée du haut, une par moment ; pas sous un texte (le doigté) : le texte passe en bleu.
        final labelled = above != null && i < above!.length && above![i] != null;
        if (arrowed.add(g) && !labelled) {
          final ys = [
            for (final (j, n) in notes.indexed)
              if (_g(j) == g) staffOf(n) - stepOf(n) * gap / 2,
          ];
          final top = min(topBottom - 5.2 * gap, ys.reduce(min) - gap * 2.4);
          c.drawPath(
            Path()
              ..moveTo(nx - gap * 0.6, top - gap * 0.9)
              ..lineTo(nx + gap * 0.6, top - gap * 0.9)
              ..lineTo(nx, top)
              ..close(),
            Paint()..color = isNow && wrong ? red : blue,
          );
        }
      }
      final ledger = Paint()
        ..color = ink
        ..strokeWidth = 1.6;
      if (!rhythmOnly) {
        for (var s = -2; s >= step; s -= 2) {
          c.drawLine(
            Offset(min(nx, hx) - gap * 0.95, bottom - s * gap / 2),
            Offset(max(nx, hx) + gap * 0.95, bottom - s * gap / 2),
            ledger,
          );
        }
        for (var s = 10; s <= step; s += 2) {
          c.drawLine(
            Offset(min(nx, hx) - gap * 0.95, bottom - s * gap / 2),
            Offset(max(nx, hx) + gap * 0.95, bottom - s * gap / 2),
            ledger,
          );
        }
      }
      final b = beats[i];
      final head = Paint()..color = color;
      c.save();
      c.translate(hx, y);
      c.rotate(-0.35);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: gap * 1.4,
        height: gap * 0.95,
      );
      if (b >= 2) {
        c.drawOval(
          r,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = gap * 0.2,
        );
      } else {
        c.drawOval(r, head);
      }
      c.restore();
      // La liaison d'expression (ADR 0118), dessinée avec sa dernière note : du côté des têtes, sous les notes quand les
      // hampes montent (en.wikipedia.org/wiki/Slur_(music)).
      if (slurs.contains(i - 1) && !slurs.contains(i)) {
        var from = i - 1;
        while (from > 0 && slurs.contains(from - 1)) {
          from--;
        }
        final run = [for (var j = from; j <= i; j++) j];
        final ys = [for (final j in run) staffOf(notes[j]) - stepOf(notes[j]) * gap / 2];
        final below = run.map((j) => stepOf(notes[j])).reduce((p, q) => p + q) / run.length < 4;
        final s = below ? 1.0 : -1.0;
        final edge = below ? ys.reduce(max) : ys.reduce(min);
        final x0 = xs[_g(from)], y0 = ys.first + s * gap * 1.0;
        final y1 = y + s * gap * 1.0;
        c.drawPath(
          Path()
            ..moveTo(x0, y0)
            ..quadraticBezierTo((x0 + nx) / 2, edge + s * gap * 2.6, nx, y1),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(2.0, gap * 0.16)
            ..strokeCap = StrokeCap.round,
        );
      }
      // Le point du staccato (ADR 0117) : sur la tête, du côté opposé à la hampe.
      if (staccato.contains(i)) {
        c.drawCircle(Offset(hx, y + (up ? 1 : -1) * gap * 1.2), max(2.5, gap * 0.24), head);
      }
      // La nuance (ADR 0116) : sous la portée, sous la première note (p, f) ou de la première à la dernière (soufflet).
      if (nuance != null && i == notes.length - 1) {
        final y0 = area + labelZone / 2, h = min(labelZone * 0.38, gap * 1.1);
        paintNuance(c, nuance!, Rect.fromLTRB(xs[0] - gap * 0.8, y0 - h, nx + gap * 0.8, y0 + h), ink);
      }
      // La hampe part de la note la plus éloignée de son bout : dessinée une fois, par cette note-là.
      final owner = up ? step == lowStep : step == highStep;
      if (b < 4 && owner) {
        final sx = up ? nx + gap * 0.64 : nx - gap * 0.64;
        final end = up
            ? bottom - highStep * gap / 2 - gap * 3.3
            : bottom - lowStep * gap / 2 + gap * 3.3;
        c.drawLine(
          Offset(sx, y),
          Offset(sx, end),
          Paint()
            ..color = color
            ..strokeWidth = gap * 0.13,
        );
        if (b == 0.5 || b == tripletBeat) {
          c.drawPath(
            Path()
              ..moveTo(sx, end)
              ..quadraticBezierTo(
                sx + gap * 1.1,
                end + (up ? 1 : -1) * gap * 0.9,
                sx + gap * 0.7,
                end + (up ? 1 : -1) * gap * 2,
              ),
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = gap * 0.18,
          );
        }
      }
      // Le point allonge la note de la moitié de sa durée (ADR 0113).
      if (b == 3 || b == 1.5) {
        c.drawCircle(Offset(hx + gap * 1.05, y - gap * 0.2), gap * 0.18, head);
      }
      // Une altération à moitié sous la clé (la portée a défilé) : on ne la montre pas.
      final accidentalShown = nx - gap * 2.3 - scroll >= clefW;
      if (!rhythmOnly && isBlack(m) && flats.contains(m) && accidentalShown) {
        // Le bémol dessiné (le caractère ♭ des polices était minuscule, émulateur 2026-11-30) : une hampe et une panse,
        // la panse sur la note.
        final bx = min(nx, hx) - gap * 2.15;
        final pen = Paint()
          ..color = color
          ..strokeWidth = max(1.6, gap * 0.14)
          ..style = PaintingStyle.stroke;
        c.drawLine(Offset(bx, y - gap * 2.1), Offset(bx, y + gap * 0.55), pen);
        c.drawPath(
          Path()
            ..moveTo(bx, y - gap * 0.15)
            ..cubicTo(bx + gap * 0.9, y - gap * 0.75, bx + gap * 1.0, y + gap * 0.05, bx, y + gap * 0.55),
          pen,
        );
      } else if (!rhythmOnly && isBlack(m) && !flats.contains(m) && accidentalShown) {
        final tp = TextPainter(
          text: TextSpan(
            text: '♯',
            style: TextStyle(fontSize: gap * 1.8, color: color),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset(min(nx, hx) - gap * 2.2, y - tp.height / 2));
      }
      if (above != null && i < above!.length && above![i] != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: above![i],
            style: TextStyle(
              fontFamily: 'Andika',
              fontSize: min(18, gap * 1.3),
              fontWeight: FontWeight.w700,
              color: isNow || g == lit
                  ? (isNow && wrong ? red : blue)
                  : const Color(0xFF6A1B9A),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          c,
          Offset(
            nx - tp.width / 2,
            fit
                ? max(0, topBottom - hi * gap - tp.height)
                : max(0, topBottom - 4 * gap - gap * 3.2),
          ),
        );
      }
      // Le nom sous la note (couleur douce pour les petits, jamais la couleur seule : le nom est écrit).
      if (labels != null && labels![i].isNotEmpty) {
        final stepDone = g < done || finished;
        final tp = label(i, stepDone);
        final box = Rect.fromCenter(
          center: Offset(nx, size.height - labelZone / 2),
          width: tp.width + 14,
          height: tp.height + 6,
        );
        // Un nom à moitié sous la clé (la portée a défilé) : on ne le montre pas.
        if (box.left - scroll < clefW) continue;
        c.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()
            ..color =
                labelColors?[i] ??
                (isNow ? const Color(0xFFE3EEFB) : Colors.white),
        );
        if (isNow) {
          c.drawRRect(
            RRect.fromRectAndRadius(box, const Radius.circular(8)),
            Paint()
              ..color = wrong ? red : blue
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
        }
        tp.paint(c, box.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
    for (final (i, rx, b) in restAt) {
      final color = _g(i) < done || finished ? green : ink;
      drawRest(c, Offset(rx, topBottom - 2 * gap), gap, b, color);
      final name = restLabels[i] ?? '';
      if (labels != null && name.isNotEmpty) {
        final tp = _text(name, labelZone, color: color);
        final box = Rect.fromCenter(
          center: Offset(rx, size.height - labelZone / 2),
          width: tp.width + 14,
          height: tp.height + 6,
        );
        if (box.left - scroll < clefW) continue;
        c.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()..color = const Color(0xFFF1F1EC),
        );
        tp.paint(c, box.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
    // Les barres de mesure (ADR 0098) : un trait vertical au milieu de la place gardée avant la mesure suivante.
    // La pause d'une mesure entière (ADR 0111), au milieu de sa mesure, son nom dessous.
    for (final MapEntry(key: g, value: mx) in measureXs.entries) {
      final color = g < done || finished ? green : ink;
      drawRest(c, Offset(mx, topBottom - 2 * gap), gap, 4, color);
      if (labels != null && measureRestLabel.isNotEmpty) {
        final tp = _text(measureRestLabel, labelZone, color: color);
        final box = Rect.fromCenter(
          center: Offset(mx, size.height - labelZone / 2),
          width: tp.width + 14,
          height: tp.height + 6,
        );
        if (box.left - scroll >= clefW) {
          c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(8)), Paint()..color = const Color(0xFFF1F1EC));
          tp.paint(c, box.center - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
    for (final (g, start) in barXs) {
      if (g + 1 >= xs.length) continue;
      final bx = start + gap * 0.8;
      final (top, bottom) = rhythmOnly
          ? (topBottom - 3.5 * gap, topBottom - 0.5 * gap)
          : (topBottom - 4 * gap, grand ? lowBottom : topBottom);
      c.drawLine(Offset(bx, top), Offset(bx, bottom), Paint()..color = ink..strokeWidth = 2);
    }
    c.restore();
    // Le chiffrage (ADR 0098), à la place de la clé en rythme : le nombre de temps sur 4 (la noire).
    if (meter case final m? when rhythmOnly) {
      final mid = topBottom - 2 * gap;
      for (final (t, dy) in [('$m', -1.0), ('4', 1.0)]) {
        final tp = TextPainter(
          text: TextSpan(
            text: t,
            style: TextStyle(fontFamily: 'Andika', fontSize: gap * 1.9, fontWeight: FontWeight.w700, color: ink, height: 1),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, Offset(clefW / 2 - tp.width / 2, mid + dy * gap * 0.95 - tp.height / 2));
      }
    }
    if (!rhythmOnly) {
      if (grand) {
        drawTrebleClef(c, Offset(gap * 1.5, topBottom - gap), gap);
        drawBassClef(c, Offset(gap * 1.2, lowBottom - 3 * gap), gap);
      } else {
        bass
            ? drawBassClef(c, Offset(gap * 1.2, topBottom - 3 * gap), gap)
            : drawTrebleClef(c, Offset(gap * 1.5, topBottom - gap), gap);
      }
    }
  }

  TextPainter _text(String s, double zone, {Color color = ink}) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: 'Andika',
        fontSize: min(22, zone * 0.5),
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(covariant ScorePainter old) =>
      old.done != done ||
      old.wrong != wrong ||
      old.lit != lit ||
      old.finished != finished ||
      old.notes != notes ||
      old.got.length != got.length ||
      old.labels != labels;
}

/// Où se placent les moments d'une partition (et les silences après certains), à partir de [start] : chacun prend au
/// moins sa largeur ([widths], selon sa durée), et deux noms voisins (moitiés de largeur [halves]) ne se touchent jamais
/// (« ré » contre « do-sol-mi », « noire » contre « demi-pause », émulateur 2026-12-04). [rests] : après le moment g,
/// un silence (sa largeur, la moitié de son nom). [bars] : après le moment g (et son silence), une barre de mesure qui
/// prend [barWidth] de plus (ADR 0098). Rend les x des moments, ceux des silences, et la fin.
(List<double>, Map<int, double>, double) scoreLayout({
  required double start,
  required List<double> widths,
  required List<double> halves,
  Map<int, (double, double)> rests = const {},
  Set<int> bars = const {},
  double barWidth = 0,
  Map<int, (double, double)> measures = const {},
  List<(int, double)>? barsOut,
  Map<int, double>? measuresOut,
}) {
  double h(int g) => g < halves.length ? halves[g] : 0;
  final xs = <double>[], restXs = <int, double>{};
  var x = start;
  for (var g = 0; g < widths.length; g++) {
    final rest = rests[g];
    var w = max(widths[g], h(g) > 0 ? h(g) * 2 + 18 : 0);
    w = max(w, h(g) + (rest?.$2 ?? h(g + 1)) + 18);
    xs.add(x);
    x += w;
    if (rest != null) {
      restXs[g] = x;
      x += max(rest.$1, rest.$2 + h(g + 1) + 18);
    }
    if (bars.contains(g)) {
      barsOut?.add((g, x));
      x += barWidth;
    }
    // Une mesure de silence (ADR 0111) : la pause au milieu, puis la barre qui la ferme.
    if (measures[g] case (final w, final half)) {
      final mw = max(w, half * 2 + 18);
      measuresOut?[g] = x + mw / 2 - barWidth * 0.233; // entre les deux barres (dessinées à 0,8 interligne du début de leur place)
      x += mw;
      barsOut?.add((g, x));
      x += barWidth;
    }
  }
  return (xs, restXs, x);
}

/// Un silence dessiné sur la ligne du milieu [mid] (ADR 0097, 0108) : la pause (4 temps), un petit rectangle suspendu
/// sous la ligne ; la demi-pause (2 temps), le même posé dessus ; le soupir (1 temps), un trait en zigzag terminé par un
/// crochet ; le demi-soupir (½ temps), un rond plein relié à un trait penché.
void drawRest(Canvas c, Offset mid, double gap, double beats, Color color) {
  if (beats >= 2) {
    c.drawRect(
      Rect.fromLTWH(mid.dx - gap * 0.75, beats >= 4 ? mid.dy : mid.dy - gap * 0.6, gap * 1.5, gap * 0.6),
      Paint()..color = color,
    );
    c.drawLine(
      Offset(mid.dx - gap * 1.1, mid.dy),
      Offset(mid.dx + gap * 1.1, mid.dy),
      Paint()
        ..color = color
        ..strokeWidth = gap * 0.12,
    );
    return;
  }
  final g = gap;
  if (beats < 1) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = g * 0.22
      ..strokeCap = StrokeCap.round;
    c.drawCircle(Offset(mid.dx - g * 0.35, mid.dy - g * 0.75), g * 0.3, Paint()..color = color);
    c.drawPath(
      Path()
        ..moveTo(mid.dx - g * 0.35, mid.dy - g * 0.5)
        ..quadraticBezierTo(mid.dx + g * 0.1, mid.dy - g * 0.35, mid.dx + g * 0.45, mid.dy - g * 1.0)
        ..lineTo(mid.dx - g * 0.05, mid.dy + g * 1.0),
      stroke..strokeJoin = StrokeJoin.round,
    );
    return;
  }
  c.drawPath(
    Path()
      ..moveTo(mid.dx - g * 0.35, mid.dy - g * 1.6)
      ..lineTo(mid.dx + g * 0.35, mid.dy - g * 0.75)
      ..lineTo(mid.dx - g * 0.3, mid.dy + g * 0.05)
      ..lineTo(mid.dx + g * 0.35, mid.dy + g * 0.8)
      ..quadraticBezierTo(mid.dx - g * 0.6, mid.dy + g * 0.6, mid.dx - g * 0.1, mid.dy + g * 1.6),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = g * 0.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}


/// Dessine une nuance (ADR 0116) dans [r] : « p » ou « f » en italique gras à gauche, ou un soufflet sur toute la largeur
/// (crescendo : deux traits qui s'ouvrent vers la droite ; decrescendo : qui se referment).
/// https://fr.wikipedia.org/wiki/Nuance_(musique)
void paintNuance(Canvas c, String sign, Rect r, Color color) {
  if (sign == 'p' || sign == 'f') {
    final tp = TextPainter(
      text: TextSpan(
        text: sign,
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: r.height * 1.2,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(r.left, r.center.dy - tp.height / 2));
    return;
  }
  final open = sign == '<';
  final pen = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(2.0, r.height * 0.09)
    ..strokeCap = StrokeCap.round;
  final tip = Offset(open ? r.left : r.right, r.center.dy);
  final wide = open ? r.right : r.left;
  c.drawLine(tip, Offset(wide, r.top + r.height * 0.15), pen);
  c.drawLine(tip, Offset(wide, r.bottom - r.height * 0.15), pen);
}

class _NuancePainter extends CustomPainter {
  _NuancePainter(this.sign, this.color);
  final String sign;
  final Color color;
  @override
  void paint(Canvas c, Size size) => paintNuance(c, sign, Offset.zero & size, color);
  @override
  bool shouldRepaint(_NuancePainter old) => old.sign != sign || old.color != color;
}

/// Les réponses d'une nuance (ADR 0116) : le signe dessiné, son nom et ce qu'il veut dire. Une mauvaise réponse est
/// marquée d'une croix et du mot « Pas celle-ci », la bonne d'une coche : jamais la couleur seule.
class _NuanceChoices extends StatelessWidget {
  const _NuanceChoices({
    required this.choices,
    required this.english,
    required this.wrong,
    required this.right,
    required this.landscape,
    required this.onChoose,
  });
  final List<String> choices;
  final bool english, landscape;
  final String? wrong, right;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    Widget one(String sign) {
      final n = nuanceNames[sign]!;
      final isWrong = sign == wrong, isRight = sign == right;
      return Semantics(
        button: true,
        label: english ? '${n.$3}, ${n.$4}' : '${n.$1}, ${n.$2}',
        child: ExcludeSemantics(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: Size(landscape ? 240 : 300, landscape ? 72 : 96),
              backgroundColor: isRight ? const Color(0xFFE3F2E1) : (isWrong ? const Color(0xFFFDECEA) : Colors.white),
              side: BorderSide(color: isRight ? green : (isWrong ? const Color(0xFFC62828) : const Color(0xFF8A938D)), width: isRight || isWrong ? 3 : 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () => onChoose(sign),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: landscape ? 64 : 84,
                  height: landscape ? 40 : 52,
                  child: CustomPaint(painter: _NuancePainter(sign, ink)),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      english ? n.$3 : n.$1,
                      style: TextStyle(fontFamily: 'Andika', fontSize: landscape ? 18 : 24, fontWeight: FontWeight.w700, color: ink),
                    ),
                    Text(
                      isWrong ? (english ? 'Not this one' : 'Pas celle-ci') : (english ? n.$4 : n.$2),
                      style: TextStyle(fontFamily: 'Andika', fontSize: landscape ? 15 : 19, color: ink),
                    ),
                  ],
                ),
                if (isWrong || isRight) ...[
                  const SizedBox(width: 10),
                  Icon(isRight ? Icons.check_circle_rounded : Icons.cancel_rounded, color: isRight ? green : const Color(0xFFC62828), size: 32),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [for (final c in choices) one(c)],
    );
  }
}
