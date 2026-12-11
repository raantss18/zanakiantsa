import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/trace.dart';
import '../l10n/l10n.dart';
import 'theme.dart';

/// Le dessin fait à la main qui se trace tout seul pendant le cours (ADR 0126). Toucher la feuille le rejoue.
/// Animations réduites sur l'appareil : le dessin est montré fini, sans mouvement.
class TraceView extends StatefulWidget {
  const TraceView({super.key, required this.trace});
  final Trace trace;

  @override
  State<TraceView> createState() => _TraceViewState();
}

class _TraceViewState extends State<TraceView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.trace.duration);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.of(context).disableAnimations ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final author = widget.trace.author;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
          child: AspectRatio(
            aspectRatio: 1 / widget.trace.ratio,
            child: Semantics(
              button: true,
              label: t('Dessin du cours. Touche pour le revoir.'),
              child: GestureDetector(
                onTap: () => _c.forward(from: 0),
                child: Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: cardShadow),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => CustomPaint(size: Size.infinite, painter: _TracePainter(widget.trace, _c.value)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (author != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tf('Dessin : {auteur}', {'auteur': author}), style: const TextStyle(fontSize: 16, color: ink)),
          ),
      ]),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.trace, this.progress);
  final Trace trace;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / traceWidth;
    for (final (s, pts) in trace.drawn(progress)) {
      final p = Paint()
        ..color = Color(0xFF000000 | s.color)
        ..strokeWidth = s.width * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (pts.length == 1) {
        canvas.drawPoints(ui.PointMode.points, [Offset(pts.first.x * k, pts.first.y * k)], p);
      } else {
        canvas.drawPath(Path()..addPolygon([for (final q in pts) Offset(q.x * k, q.y * k)], false), p);
      }
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) => old.progress != progress || old.trace != trace;
}
