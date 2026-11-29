import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../activities/piano.dart';
import '../app_state.dart';
import '../audio/piano_sound.dart';
import '../audio/sfx.dart';
import '../core/improv.dart';
import '../core/piano.dart';
import '../l10n/l10n.dart';
import 'chess_play.dart';
import 'theme.dart';
import 'universe.dart';

/// « Improviser » (ADR 0085) : une boucle d'accompagnement jouée par l'app, l'enfant invente sa mélodie ; les notes
/// conseillées sont en bleu (écrites aussi : le nom reste sur chaque touche), l'accord en cours est écrit en grand. Pas
/// de bonne ou de mauvaise réponse : à la fin, un mot sur ce qu'il a joué, et il peut réécouter son improvisation.
class ImprovPage extends StatefulWidget {
  const ImprovPage({super.key});
  @override
  State<ImprovPage> createState() => _ImprovPageState();
}

const _bpm = 84.0;

Uint8List _backingWav(int mode) {
  // Une note n'est calculée qu'une fois, même si elle revient à chaque mesure (préparation bien plus rapide).
  final memo = <int, Float64List>{};
  return wav(
    renderBacking(
      improvModes[mode],
      _bpm,
      sampleRate,
      (m) => memo[m] ??= pianoSamples(m, seconds: 1.4),
    ),
  );
}

class _ImprovPageState extends State<ImprovPage> {
  late final AppState app = AppScope.of(context);
  final _band = AudioPlayer();
  int mode = 0;
  bool running = false, loading = false, replaying = false;
  DateTime _start = DateTime(0);
  final played = <(double, int)>[];
  Timer? _tick;
  int bar = 0;
  final _cache = <int, Uint8List>{};

  double get _barSeconds => 4 * 60 / _bpm;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    PianoSound.prepare(parseNote('do4'), parseNote('do6'));
    _prefetch(0);
  }

  /// L'accompagnement se prépare dès qu'on choisit une étape : « Lancer la musique » part alors tout de suite.
  Future<void> _prefetch(int m) async {
    if (_cache.containsKey(m)) return;
    final bytes = await compute(_backingWav, m);
    _cache[m] ??= bytes;
  }

  @override
  void dispose() {
    _tick?.cancel();
    _band.dispose();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  Future<void> _startBand() async {
    if (loading) return;
    setState(() => loading = true);
    app.voice.stopMusic();
    final bytes = _cache[mode] ??= await compute(_backingWav, mode);
    if (!mounted) return;
    await _band.setReleaseMode(ReleaseMode.loop);
    await _band.play(BytesSource(bytes, mimeType: 'audio/wav'));
    _start = DateTime.now();
    played.clear();
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final b = (_elapsed() / _barSeconds).floor();
      if (b != bar && mounted) setState(() => bar = b);
    });
    setState(() {
      loading = false;
      running = true;
      bar = 0;
    });
  }

  double _elapsed() => DateTime.now().difference(_start).inMilliseconds / 1000;

  Future<void> _stopBand() async {
    _tick?.cancel();
    await _band.stop();
    if (mounted) setState(() => running = false);
  }

  void _key(int m) {
    PianoSound.play(m, app.voice.playWav);
    if (running && !replaying) played.add((_elapsed(), m));
  }

  /// Réécouter : la boucle repart, et les notes de l'enfant sont rejouées à leur place.
  Future<void> _replay() async {
    if (played.isEmpty) return;
    final notes = [...played];
    await _stopBand();
    setState(() => replaying = true);
    await _startBand();
    for (final (t, m) in notes) {
      final wait =
          (t * 1000).round() - DateTime.now().difference(_start).inMilliseconds;
      if (wait > 0) await Future<void>.delayed(Duration(milliseconds: wait));
      if (!mounted || !replaying) return;
      PianoSound.play(m, app.voice.playWav);
    }
    played
      ..clear()
      ..addAll(notes);
    if (mounted) setState(() => replaying = false);
  }

  String _feedback() {
    final m = improvModes[mode];
    if (played.length < 4) {
      return t('Joue quelques notes sur la musique, à ton idée.');
    }
    final ok = inAdvice(m, played, _barSeconds);
    return ok > 0.8
        ? tf(
            'Bravo : {n} notes, presque toutes dans les notes conseillées. Ça sonne !',
            {'n': played.length},
          )
        : tf(
            '{n} notes. Essaie de rester sur les touches bleues : écoute comme ça sonne mieux.',
            {'n': played.length},
          );
  }

  @override
  Widget build(BuildContext context) {
    final english = appLang == 'en';
    final m = improvModes[mode];
    final name = m.progression[bar % m.progression.length];
    final chord = improvChords[name]!;
    final advice = advised(m, bar);
    final low = parseNote('do4'), high = parseNote('do6');
    return Scaffold(
      body: UniverseBackground(
        universe: app.universe,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (_, k) {
              return Column(
                children: [
                  pageHeader(context, t('Improviser')),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    // Une seule rangée qui défile : sur deux rangées, l'accord en cours n'avait plus de place.
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (j, x) in improvModes.indexed)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${j + 1}. ${english ? x.en : x.fr}',
                                  style: const TextStyle(
                                    fontFamily: 'Andika',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                selected: j == mode,
                                onSelected: (_) async {
                                  await _stopBand();
                                  setState(() {
                                    mode = j;
                                    played.clear();
                                    bar = 0;
                                  });
                                  _prefetch(j);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFF8A938D),
                                ),
                              ),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      english ? m.textEn : m.textFr,
                                      style: const TextStyle(
                                        fontFamily: 'Andika',
                                        fontSize: 18,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    if (running)
                                      Semantics(
                                        liveRegion: true,
                                        child: Row(
                                          children: [
                                            Text(
                                              t('Accord : '),
                                              style: const TextStyle(
                                                fontFamily: 'Andika',
                                                fontSize: 20,
                                                color: ink,
                                              ),
                                            ),
                                            Text(
                                              english ? chord.$4 : chord.$3,
                                              style: const TextStyle(
                                                fontFamily: 'Fredoka',
                                                fontSize: 34,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF6A1B9A),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              tf('mesure {n} sur {total}', {
                                                'n':
                                                    bar % m.progression.length +
                                                    1,
                                                'total': m.progression.length,
                                              }),
                                              style: const TextStyle(
                                                fontFamily: 'Andika',
                                                fontSize: 16,
                                                color: Color(0xFF55605A),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Text(
                                        _feedback(),
                                        style: const TextStyle(
                                          fontFamily: 'Andika',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: ink,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 200,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 56),
                                    textStyle: const TextStyle(
                                      fontFamily: 'Andika',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: loading
                                      ? null
                                      : (running ? _stopBand : _startBand),
                                  icon: Icon(
                                    running
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  label: Text(
                                    loading
                                        ? t('Je prépare…')
                                        : (running
                                              ? t('Arrêter la musique')
                                              : t('Lancer la musique')),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 56),
                                    backgroundColor: Colors.white,
                                    textStyle: const TextStyle(
                                      fontFamily: 'Andika',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: played.isEmpty || replaying
                                      ? null
                                      : _replay,
                                  icon: const Icon(Icons.replay_rounded),
                                  label: Text(t('Réécouter mon improvisation')),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: PianoKeyboard(
                      low: low,
                      high: high,
                      names: true,
                      english: english,
                      guide: {
                        for (var n = low; n <= high; n++)
                          if (advice.contains(n % 12)) n,
                      },
                      onKey: _key,
                      height: (k.maxHeight * 0.33).clamp(110.0, 220.0),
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
