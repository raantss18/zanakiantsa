import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../content/content.dart';
import '../core/progress.dart';
import '../l10n/l10n.dart';
import 'chess_play.dart';
import 'session.dart';
import 'theme.dart';
import 'universe.dart';

/// La carte de progression d'un domaine (ADR 0089, innovation choisie par Antsa) : un chemin qui serpente, classe par
/// classe, une étape par notion. Acquise : coche verte ; « Tu es ici » : la notion à apprendre maintenant, plus grande,
/// en bleu ; pas encore commencée : rond blanc ; la classe suivante, fermée, avec un cadenas (ADR 0081). Chaque état a son
/// icône et son mot, jamais la couleur seule. Toucher une étape ouverte lance la leçon (diagnostic et cours compris).
class ProgressMapPage extends StatefulWidget {
  const ProgressMapPage({super.key, required this.topic});
  final String topic;
  @override
  State<ProgressMapPage> createState() => _ProgressMapPageState();
}

enum _Step { done, here, open, started, locked }

/// Le nom d'une étape sur la carte : plus large et sur quatre lignes au plus sur tablette, où les noms longs (jusqu'à
/// 63 lettres) tiennent en entier ; trois lignes sur téléphone (revue des écrans, 2026-12-07).
double mapLabelWidth(double mapWidth) => mapWidth >= 560 ? 190 : 160;
int mapLabelLines(double mapWidth) => mapWidth >= 560 ? 4 : 3;

class _ProgressMapPageState extends State<ProgressMapPage> {
  final _scroll = ScrollController();
  bool _scrolled = false;

  // 160 : place pour un nom sur trois ou quatre lignes sous le rond (« Comment se déplacent les ani… » était coupé, revue des
  // écrans du 2026-12-07).
  static const _rowH = 160.0, _bandH = 56.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  _Step _state(Progress p, Skill s, int classe) {
    if (!p.choosable(s.id, classe)) return _Step.locked;
    if (p.earned(s.id) || p.skipped(s.id)) return _Step.done;
    if (s.id == p.newSkill) return _Step.here;
    return p.answersOf(s.id).isEmpty ? _Step.open : _Step.started;
  }

  Future<void> _open(AppState app, Skill s) async {
    await app.voice.stop();
    final r = await SessionResume.loadKey(
      app,
      SessionResume.keyFor(SessionResume.lecon, widget.topic, s.id),
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SessionPage(topic: widget.topic, lesson: s.id, resume: r),
      ),
    );
    await app.refresh();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tp = app.topic(widget.topic);
    final p = app.progressOf(tp);
    final classe = app.schoolClass;
    final shown = [
      for (final s in tp.skills)
        if (p.visible(s.id)) s,
    ];
    final done = shown.where((s) => p.earned(s.id) || p.skipped(s.id)).length;
    return Scaffold(
      body: UniverseBackground(
        universe: app.universe,
        child: SafeArea(
          child: Column(
            children: [
              pageHeader(context, tf('Ma carte : {topic}', {'topic': tp.name})),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  tf(singular(done) ? '{done} étape sur {total} : continue le chemin !' : '{done} étapes sur {total} : continue le chemin !', {
                    'done': done,
                    'total': shown.length,
                  }),
                  style: const TextStyle(
                    fontFamily: 'Andika',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, k) {
                    final w = min(k.maxWidth, 640.0);
                    // Positions : un zigzag gauche-milieu-droite-milieu, et une bande avec le nom de la classe quand elle change.
                    final nodes = <(Skill, Offset, _Step)>[];
                    final bands = <(String, double)>[];
                    var y = 16.0;
                    String? level;
                    for (final (i, s) in shown.indexed) {
                      if (s.level != level) {
                        level = s.level;
                        bands.add((t(s.level), y));
                        y += _bandH;
                      }
                      const xs = [0.22, 0.5, 0.78, 0.5];
                      nodes.add((
                        s,
                        Offset(w * xs[i % 4], y + 40),
                        _state(p, s, classe),
                      ));
                      y += _rowH;
                    }
                    final height = y + 24;
                    final here = nodes
                        .where((n) => n.$3 == _Step.here)
                        .firstOrNull;
                    if (!_scrolled && here != null) {
                      _scrolled = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scroll.hasClients) {
                          _scroll.jumpTo(
                            (here.$2.dy - k.maxHeight / 2).clamp(
                              0.0,
                              _scroll.position.maxScrollExtent,
                            ),
                          );
                        }
                      });
                    }
                    return SingleChildScrollView(
                      controller: _scroll,
                      child: Center(
                        child: SizedBox(
                          width: w,
                          height: height,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _PathPainter([
                                    for (final n in nodes)
                                      (n.$2, n.$3 == _Step.locked),
                                  ]),
                                ),
                              ),
                              for (final (label, by) in bands)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: by,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ink,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        label,
                                        style: const TextStyle(
                                          fontFamily: 'Fredoka',
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              for (final (s, at, st) in nodes)
                                Positioned(
                                  left: at.dx - mapLabelWidth(w) / 2,
                                  top: at.dy - 38,
                                  width: mapLabelWidth(w),
                                  child: _Node(
                                    skill: s,
                                    state: st,
                                    mapWidth: w,
                                    onTap: st == _Step.locked
                                        ? null
                                        : () => _open(app, s),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({required this.skill, required this.state, required this.mapWidth, this.onTap});
  final Skill skill;
  final double mapWidth;
  final _Step state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (fill, icon, word) = switch (state) {
      _Step.done => (
        const Color(0xFF2E7D32),
        Icons.check_rounded,
        t('Acquise'),
      ),
      _Step.here => (
        const Color(0xFF1565C0),
        Icons.play_arrow_rounded,
        t('Tu es ici'),
      ),
      _Step.started => (
        const Color(0xFFF2A100),
        Icons.more_horiz_rounded,
        t('En cours'),
      ),
      _Step.open => (Colors.white, Icons.circle_outlined, t('À découvrir')),
      _Step.locked => (
        const Color(0xFFCFD8DC),
        Icons.lock_rounded,
        t('Bientôt'),
      ),
    };
    final big = state == _Step.here;
    final size = big ? 76.0 : 60.0;
    return Semantics(
      button: onTap != null,
      label: '${skill.title}, $word',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(color: ink, width: big ? 4 : 2),
                boxShadow: big
                    ? const [
                        BoxShadow(
                          color: Color(0x551565C0),
                          blurRadius: 16,
                          spreadRadius: 4,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                icon,
                size: size * 0.55,
                color: state == _Step.open || state == _Step.locked
                    ? ink
                    : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            // Un fond clair sous le nom : le chemin passe derrière sans le rendre illisible.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xE6FFFFFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      skill.title,
                      textAlign: TextAlign.center,
                      maxLines: mapLabelLines(mapWidth),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Andika',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: state == _Step.locked
                            ? const Color(0xFF55605A)
                            : ink,
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: Text(
                      word,
                      style: TextStyle(
                        fontFamily: 'Andika',
                        fontSize: 13,
                        fontWeight: big ? FontWeight.w800 : FontWeight.w600,
                        color: const Color(0xFF55605A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le chemin entre les étapes : plein jusqu'à la classe fermée, en pointillé ensuite.
class _PathPainter extends CustomPainter {
  _PathPainter(this.points);
  final List<(Offset, bool)> points;

  @override
  void paint(Canvas c, Size size) {
    for (var i = 0; i + 1 < points.length; i++) {
      final (a, _) = points[i];
      final (b, locked) = points[i + 1];
      final paint = Paint()
        ..color = locked ? const Color(0xFF9EA7A2) : const Color(0xFFB08A4E)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(a.dx, mid.dy, mid.dx, mid.dy)
        ..quadraticBezierTo(b.dx, mid.dy, b.dx, b.dy);
      if (!locked) {
        c.drawPath(path, paint);
      } else {
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 24) {
            c.drawPath(m.extractPath(d, min(d + 12, m.length)), paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => true;
}
