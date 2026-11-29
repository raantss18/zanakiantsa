import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../activities/piano.dart';
import '../app_state.dart';
import '../audio/piano_sound.dart';
import '../audio/pitch.dart';
import '../content/content.dart';
import '../core/piano.dart';
import '../core/songbook.dart';
import '../l10n/l10n.dart';
import 'adaptive.dart';
import 'chess_play.dart';
import 'theme.dart';
import 'universe.dart';

/// « Mes partitions » (ADR 0085) : l'entraînement du piano, comme la partie contre le robot aux échecs. Chaque air a
/// trois niveaux ; un niveau s'ouvre avec deux étoiles au précédent.

const _storeKey = 'piano_partitions';

Future<Map<String, int>> loadSongStars(AppState app) async =>
    decodeSongStars(await app.store.get(_storeKey));

Future<void> saveSongStars(
  AppState app,
  String song,
  int level,
  int stars,
) async {
  final m = await loadSongStars(app);
  if ((m['$song:$level'] ?? 0) >= stars) return;
  m['$song:$level'] = stars;
  await app.store.set(_storeKey, encodeSongStars(m));
}

String _stars(int n) => n == 0 ? '☆☆☆' : '★' * n + '☆' * (3 - n);

class SongsPage extends StatefulWidget {
  const SongsPage({super.key});
  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage> {
  late final AppState app = AppScope.of(context);
  Map<String, int> stars = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final m = await loadSongStars(app);
    if (mounted) setState(() => stars = m);
  }

  @override
  Widget build(BuildContext context) {
    final english = appLang == 'en';
    return Scaffold(
      body: UniverseBackground(
        universe: app.universe,
        child: SafeArea(
          child: Column(
            children: [
              pageHeader(context, t('Mes partitions')),
              Expanded(
                child: ListView(
                  padding: readablePadding(context),
                  children: [
                    for (final s in songbook)
                      Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title(english),
                                style: const TextStyle(
                                  fontFamily: 'Fredoka',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                              Text(
                                s.source,
                                style: const TextStyle(
                                  fontFamily: 'Andika',
                                  fontSize: 15,
                                  color: Color(0xFF55605A),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (var l = 0; l < songLevels.length; l++)
                                    _levelButton(s, l, english),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelButton(Song s, int l, bool english) {
    final open = songLevelOpen(stars, s.id, l);
    final got = stars['${s.id}:$l'] ?? 0;
    final name = english ? songLevelsEn[l] : songLevels[l];
    return Semantics(
      button: true,
      label: open
          ? '$name, ${tf('{n} étoiles sur 3', {'n': got})}'
          : '$name, ${t('fermé : deux étoiles au niveau d\'avant')}',
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(150, 64),
          backgroundColor: open ? Colors.white : const Color(0xFFECEFF1),
        ),
        onPressed: !open
            ? null
            : () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SongPlayPage(song: s, level: l),
                  ),
                );
                _load();
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${l + 1}. $name',
              style: const TextStyle(
                fontFamily: 'Andika',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            Text(
              open ? _stars(got) : '🔒',
              style: const TextStyle(fontSize: 18, color: Color(0xFFF2A100)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Jouer un air : la partition défile, l'app attend les bonnes touches (pas à pas) ou garde le tempo (en mesure).
class SongPlayPage extends StatefulWidget {
  const SongPlayPage({super.key, required this.song, required this.level});
  final Song song;
  final int level;
  @override
  State<SongPlayPage> createState() => _SongPlayPageState();
}

class _SongPlayPageState extends State<SongPlayPage> {
  late final AppState app = AppScope.of(context);
  late final steps = songSteps(widget.song, widget.level);
  int i = 0, errors = 0;
  final pressed = <int>{};
  final times = <int>[];
  int? wrong;
  bool inTime = false, playing = false, finished = false;
  int shown = -1;
  StreamSubscription<int>? _mic;
  DateTime _quiet = DateTime(0);

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    final all = [for (final s in steps) ...s.all];
    PianoSound.prepare(all.reduce(min), all.reduce(max));
  }

  @override
  void dispose() {
    _mic?.cancel();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _sound(int m) {
    PianoSound.play(m, app.voice.playWav);
    _quiet = DateTime.now().add(const Duration(milliseconds: 600));
  }

  /// L'app joue l'air en entier (mélodie et main gauche), la note en cours s'allume.
  Future<void> _listen() async {
    if (playing) return;
    setState(() => playing = true);
    for (final (k, s) in steps.indexed) {
      if (!mounted || !playing) break;
      setState(() => shown = k);
      for (final m in s.all) {
        _sound(m);
      }
      await Future<void>.delayed(
        Duration(milliseconds: (s.beats * 520).round()),
      );
    }
    if (mounted) {
      setState(() {
        playing = false;
        shown = -1;
      });
    }
  }

  void _key(int m, {bool fromMic = false}) {
    if (!fromMic) _sound(m);
    if (finished || playing) return;
    final s = steps[i];
    // Au vrai piano, le micro n'entend que la mélodie : la main gauche est jouée sur l'instrument, sans vérification.
    if (fromMic) {
      if (m % 12 != s.melody % 12) return;
      pressed.addAll(s.all);
    } else if (s.all.contains(m)) {
      pressed.add(m);
    } else {
      setState(() {
        errors++;
        wrong = m;
      });
      return;
    }
    if (pressed.containsAll(s.all)) {
      times.add(DateTime.now().millisecondsSinceEpoch);
      setState(() {
        pressed.clear();
        wrong = null;
        i++;
      });
      if (i == steps.length) _finish();
    } else {
      setState(() {});
    }
  }

  Future<void> _finish() async {
    final kept =
        !inTime ||
        rhythmOk([for (final s in steps) s.beats], times, tolerance: 0.4);
    final stars = songStars(errors, rhythmKept: kept);
    setState(() => finished = true);
    await saveSongStars(app, widget.song.id, widget.level, stars);
    if (!mounted) return;
    final english = appLang == 'en';
    final next = widget.level + 1 < songLevels.length && stars >= 2;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          t('Bravo !'),
          style: const TextStyle(fontFamily: 'Fredoka', fontSize: 30),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _stars(stars),
              style: const TextStyle(fontSize: 44, color: Color(0xFFF2A100)),
            ),
            Text(
              errors == 0
                  ? t('Aucune fausse note.')
                  : tf('{n} fausses notes.', {'n': errors}),
              style: const TextStyle(fontFamily: 'Andika', fontSize: 20),
            ),
            if (inTime && !kept)
              Text(
                t('Le rythme n\'était pas encore tout à fait régulier.'),
                style: const TextStyle(fontFamily: 'Andika', fontSize: 18),
              ),
            if (next)
              Text(
                tf('Le niveau « {niveau} » est ouvert.', {
                  'niveau': english
                      ? songLevelsEn[widget.level + 1]
                      : songLevels[widget.level + 1],
                }),
                style: const TextStyle(
                  fontFamily: 'Andika',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(140, 56)),
            onPressed: () {
              Navigator.pop(c);
              setState(() {
                i = errors = 0;
                times.clear();
                finished = false;
              });
            },
            child: Text(t('Rejouer')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(140, 56)),
            onPressed: () {
              Navigator.pop(c);
              Navigator.pop(context);
            },
            child: Text(t('Terminer')),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleMic() async {
    if (_mic != null) {
      await _mic!.cancel();
      setState(() => _mic = null);
      return;
    }
    if (!await PianoMicrophone.permission() || !mounted) return;
    setState(() {
      _mic =
          PianoMicrophone.notes(
            expected: () => i < steps.length ? steps[i].melody : null,
          ).listen(
            (m) {
              if (playing || DateTime.now().isBefore(_quiet)) return;
              _key(m, fromMic: true);
            },
            onError: (Object _) {
              if (mounted) setState(() => _mic = null);
            },
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final english = appLang == 'en';
    final small = topicBand == 'petits', big = topicBand == 'grands';
    final melody = [for (final s in steps) s.melody];
    final all = [for (final s in steps) ...s.all];
    final lowest = all.reduce(min), highest = all.reduce(max);
    var low = lowest - lowest % 12;
    if (lowest < low) low -= 12;
    var high = max(highest, low + 12);
    while (isBlack(high)) {
      high++;
    }
    final title =
        '${widget.song.title(english)} · ${english ? songLevelsEn[widget.level] : songLevels[widget.level]}';
    return Scaffold(
      body: UniverseBackground(
        universe: app.universe,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (_, k) {
              final button = TextStyle(
                fontFamily: 'Andika',
                fontSize: k.maxHeight < 500 ? 15 : 18,
                fontWeight: FontWeight.w700,
              );
              return Column(
                children: [
                  pageHeader(context, title),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Column(
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      6,
                                      10,
                                      4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFF8A938D),
                                      ),
                                    ),
                                    child: Semantics(
                                      image: true,
                                      label: t('La partition à jouer'),
                                      child: CustomPaint(
                                        painter: ScorePainter(
                                          notes: melody,
                                          beats: [
                                            for (final s in steps) s.beats,
                                          ],
                                          done: finished ? steps.length : i,
                                          finished: finished,
                                          wrong: wrong != null,
                                          lit: shown,
                                          labels: big
                                              ? null
                                              : [
                                                  for (final m in melody)
                                                    noteName(
                                                      m,
                                                      english: english,
                                                    ),
                                                ],
                                          labelColors: small
                                              ? [
                                                  for (final m in melody)
                                                    noteColors[m % 12],
                                                ]
                                              : null,
                                          above: widget.level == 0
                                              ? null
                                              : [
                                                  for (final s in steps)
                                                    s.chord == null
                                                        ? null
                                                        : (english
                                                              ? s.chord!.en
                                                              : s.chord!.fr),
                                                ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 190,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 52),
                                          textStyle: button,
                                        ),
                                        onPressed: playing
                                            ? () => setState(
                                                () => playing = false,
                                              )
                                            : _listen,
                                        icon: Icon(
                                          playing
                                              ? Icons.stop_rounded
                                              : Icons.hearing_rounded,
                                        ),
                                        label: Text(
                                          playing
                                              ? t('Arrêter')
                                              : t('Écouter l\'air'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      // Pas à pas : l'app attend. En mesure : le rythme compte aussi (une étoile de moins s'il n'est pas tenu).
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 52),
                                          textStyle: button,
                                          backgroundColor: Colors.white,
                                        ),
                                        onPressed: () =>
                                            setState(() => inTime = !inTime),
                                        icon: Icon(
                                          inTime
                                              ? Icons.timer_rounded
                                              : Icons.touch_app_rounded,
                                        ),
                                        label: Text(
                                          inTime
                                              ? t('En mesure')
                                              : t('Pas à pas'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 52),
                                          textStyle: button,
                                          backgroundColor: _mic != null
                                              ? const Color(0xFFE3F2E1)
                                              : Colors.white,
                                        ),
                                        onPressed: _toggleMic,
                                        icon: Icon(
                                          _mic != null
                                              ? Icons.mic_rounded
                                              : Icons.piano_rounded,
                                        ),
                                        label: Text(
                                          _mic != null
                                              ? t('J\'écoute… (arrêter)')
                                              : t('Mon vrai piano'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          PianoKeyboard(
                            low: low,
                            high: high,
                            names: !big,
                            colors: small,
                            english: english,
                            // Le guide : les touches à jouer maintenant (sauf à 12 ans et plus, qui lisent la partition).
                            guide: finished || big
                                ? const {}
                                : steps[i].all.difference(pressed),
                            lit: shown >= 0 && shown < steps.length
                                ? steps[shown].all
                                : pressed,
                            wrong: wrong,
                            onKey: _key,
                            height: (k.maxHeight * 0.36).clamp(110.0, 220.0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
