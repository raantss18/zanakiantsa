import 'dart:async';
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
/// Selon l'âge (ADR 0066) : jusqu'à 7 ans, chaque touche a sa couleur **et** son nom écrit (jamais la couleur seule) ;
/// de 8 à 11 ans, les noms seulement ; à partir de 12 ans, les noms seulement pendant le cours et la correction. En mode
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
  int? pressed, wrong, shown;
  bool _playing = false, _examplePlayed = false;
  int _demoIndex = -1;

  bool get _small => topicBand == 'petits';
  bool get _big => topicBand == 'grands';

  @override
  void initState() {
    super.initState();
    a.addListener(_changed);
    if (micWanted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleMic());
    }
    a.show('question').then((_) {
      // Un air : l'app le joue une fois avant que l'enfant essaie (comme le professeur au piano).
      if (!a.example && mounted && mode == 'air') _demo();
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
            expected: () => mode == 'rythme' || done >= task.notes.length
                ? null
                : task.notes[done],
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

  void _changed() {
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
      final beats = task.beats;
      for (final (i, m) in task.notes.indexed) {
        if (!mounted) return;
        setState(() {
          shown = m;
          _demoIndex = i;
        });
        a.speech.playWav(pianoWav(m));
        _hush((task.beats[i] * 480).round() + 700);
        await Future<void>.delayed(
          Duration(milliseconds: (beats[i] * 480).round()),
        );
      }
    } finally {
      _playing = false;
      if (mounted) setState(() => shown = null);
    }
  }

  void _key(int m, {bool fromMic = false}) {
    // Une note venue du vrai piano ne rejoue pas de son ; sur un vrai piano, l'octave importe peu.
    if (fromMic) {
      final want = mode == 'rythme' || done >= task.notes.length
          ? m
          : task.notes[done];
      if (m % 12 == want % 12) m = want;
    } else {
      a.speech.playWav(pianoWav(m));
      _hush();
    }
    setState(() => pressed = m);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted && pressed == m) setState(() => pressed = null);
    });
    if (a.busy || a.finished || _playing || a.example && !a.exampleDone) return;
    if (mode == 'rythme') {
      // Rythme : n'importe quelle touche ; c'est l'écart entre les frappes qui compte.
      taps.add(DateTime.now().millisecondsSinceEpoch);
      setState(() => done++);
      if (done == task.notes.length) {
        final ok = rhythmOk(task.beats, taps);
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
    if (task.accepts(done, m)) {
      setState(() {
        done++;
        wrong = null;
      });
      if (done == task.notes.length) a.submit(true);
      return;
    }
    setState(() => wrong = m);
    if (mode == 'trouver' || mode == 'lire') {
      a.submit(false);
      return;
    }
    // Une suite ou un air : on garde ce qui est joué juste ; à la troisième erreur, on recommence avec de l'aide.
    errors++;
    if (errors >= 3) {
      a.submit(false);
      setState(() {
        done = 0;
        errors = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final english = appLang == 'en';
    final reveal = a.demonstrate || a.solved || a.example;
    // Lire et trouver : c'est la portée ou les touches noires qu'on regarde, pas un nom écrit (sinon la réponse est
    // donnée) ; les noms reviennent pendant le cours et la correction.
    final hint = mode == 'lire' || mode == 'trouver';
    final names = hint ? reveal && mode != 'lire' : (!_big || reveal);
    return LayoutBuilder(
      builder: (_, k) {
        final wide = k.maxWidth >= 600;
        // Trouver une note : le clavier ne commence pas toujours au même endroit (question.b), la note est à chercher.
        // Ailleurs, il part du do sous la note la plus grave (do3 pour la main gauche, do4 pour la droite) et va au moins
        // jusqu'à la plus aiguë.
        final lowest = task.notes.reduce(min), highest = task.notes.reduce(max);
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
        return PlayScroll(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (mode == 'lire')
                Semantics(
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
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (mode == 'rythme')
                      for (final (i, b) in task.beats.indexed)
                        _RhythmChip(
                          beats: b,
                          label: english
                              ? rhythmNames[b]!.$2
                              : rhythmNames[b]!.$1,
                          state: i < done
                              ? _ChipState.done
                              : (i == done && !a.finished
                                    ? _ChipState.now
                                    : _ChipState.next),
                          lit: shown != null && i == _demoIndex,
                        )
                    else
                      for (final (i, m) in task.notes.indexed)
                        _NoteChip(
                          label: noteName(m, english: english),
                          color: _small ? noteColors[m % 12] : Colors.white,
                          state: i < done
                              ? _ChipState.done
                              : (i == done && !a.finished
                                    ? _ChipState.now
                                    : _ChipState.next),
                          big: mode == 'trouver',
                        ),
                  ],
                ),
              const SizedBox(height: 20),
              PianoKeyboard(
                low: low,
                high: high,
                names: names,
                colors: _small && (!hint || reveal && mode != 'lire'),
                english: english,
                lit: {?shown, ?pressed},
                wrong: wrong,
                onKey: _key,
                height: min(220, max(160, k.maxWidth * 0.3)),
              ),
              const SizedBox(height: 16),
              // Côte à côte : l'un sous l'autre, le second passait sous « J'ai compris » sur la tablette (vu à l'émulateur).
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(220, 64),
                      textStyle: const TextStyle(
                        fontFamily: 'Andika',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _playing ? null : _demo,
                    icon: const Icon(Icons.hearing_rounded, size: 32),
                    label: Text(t('Écouter le modèle')),
                  ),
                  // Le vrai piano : l'app écoute au micro et avance quand la bonne note sonne (jamais enregistré ni envoyé).
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(220, 56),
                      backgroundColor: _mic != null
                          ? const Color(0xFFE3F2E1)
                          : Colors.white,
                      textStyle: const TextStyle(
                        fontFamily: 'Andika',
                        fontSize: 20,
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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _ChipState { done, now, next }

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
    this.names = true,
    this.colors = false,
    this.english = false,
    this.lit = const {},
    this.wrong,
    this.height = 220,
  });
  final int low, high;
  final ValueChanged<int> onKey;
  final bool names, colors, english;
  final Set<int> lit;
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
            : (lit.contains(m) ? const Color(0xFFFFD54F) : base);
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
    this.label,
    this.labelColor,
  });
  final String semantics;
  final Color color, border;
  final double radius;
  final VoidCallback onTap;
  final String? label;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantics,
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
        ? _bassClef(c, Offset(gap * 1.4, bottom - 3 * gap), gap)
        : _clef(c, Offset(gap * 1.6, bottom - gap), gap);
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

  /// Clé de sol simplifiée : une spirale autour de la ligne du sol, une tige et une boucle en bas.
  void _clef(Canvas c, Offset solLine, double gap) {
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
  void _bassClef(Canvas c, Offset faLine, double gap) {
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

  @override
  bool shouldRepaint(covariant StaffPainter old) =>
      old.midi != midi || old.bass != bass;
}

/// Une figure de note (ronde, blanche, noire, croche) dessinée, avec son nom écrit dessous ; elle grandit avec sa durée.
class _RhythmChip extends StatelessWidget {
  const _RhythmChip({
    required this.beats,
    required this.label,
    required this.state,
    this.lit = false,
  });
  final double beats;
  final String label;
  final _ChipState state;
  final bool lit;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    width: 64 + 22 * beats,
    height: 120,
    decoration: BoxDecoration(
      color: lit
          ? const Color(0xFFFFD54F)
          : (state == _ChipState.done ? const Color(0xFFE3F2E1) : Colors.white),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: state == _ChipState.now ? ink : const Color(0xFF8A938D),
        width: state == _ChipState.now ? 4 : 1.5,
      ),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 40,
          height: 70,
          child: CustomPaint(painter: NoteFigurePainter(beats)),
        ),
        FittedBox(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Andika',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Dessin d'une figure de note : tête vide (ronde, blanche) ou pleine (noire, croche), hampe sauf pour la ronde,
/// crochet pour la croche, point pour la blanche pointée.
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
      if (beats == 0.5) {
        c.drawPath(
          Path()
            ..moveTo(x, 6)
            ..quadraticBezierTo(x + 14, 16, x + 10, 32),
          stroke,
        );
      }
    }
    if (beats == 3) {
      c.drawCircle(head + const Offset(19, 0), 3, Paint()..color = ink);
    }
  }

  @override
  bool shouldRepaint(covariant NoteFigurePainter old) => old.beats != beats;
}
