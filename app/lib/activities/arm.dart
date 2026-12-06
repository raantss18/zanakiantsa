import 'dart:math';

import 'package:flutter/material.dart';

import '../ui/theme.dart';
import 'explore.dart';

/// Le bras vu de côté, qu'on plie avec le doigt (ADR 0102). Programme de CE2 2026 (cycle 2, annexe 1, « Croissance et
/// mouvement ») : « modéliser un mouvement de flexion/extension » ; « l'élève identifie les muscles qui permettent de
/// plier (le biceps), et de tendre (le triceps) le bras ». Le muscle qui se contracte raccourcit et gonfle : le biceps
/// quand le bras se plie, le triceps quand il se tend. Schéma simplifié : un seul faisceau par muscle, ses tendons, la
/// main fermée.

const armParts = {
  'biceps': 'le biceps',
  'triceps': 'le triceps',
  'humerus': "l'humérus",
  'avant-bras': "les os de l'avant-bras",
  'coude': 'le coude',
};

/// Le pli du bras au départ : un peu plié, pour que les deux muscles se voient.
const armRestBend = 0.35;

/// L'angle le plus fermé du coude, en degrés (bras tendu : 0).
const armMaxAngle = 130.0;

/// L'échelle et l'origine : le dessin tient dans 100 × 80 unités, centré.
(double, Offset) armFrame(Size s) {
  final k = min(s.width / 100, s.height / 80);
  return (k, Offset((s.width - 100 * k) / 2, (s.height - 80 * k) / 2));
}

/// Le coude, en unités du dessin : le bras pivote autour de lui.
const _elbow = Offset(52, 54);

/// Le pli [bend] (0 tendu, 1 plié au plus) que donne un doigt posé en [p] : l'angle de l'avant-bras autour du coude.
double armBendAt(Size s, Offset p) {
  final (k, o) = armFrame(s);
  final d = (p - o) / k - _elbow;
  final angle = atan2(-d.dy, d.dx) * 180 / pi;
  return (angle.clamp(0.0, armMaxAngle)) / armMaxAngle;
}

/// Les grandeurs du bras pour un pli donné, en unités du dessin.
class _Arm {
  _Arm(this.bend) {
    final a = bend * armMaxAngle * pi / 180;
    dir = Offset(cos(a), -sin(a));
    top = Offset(dir.dy, -dir.dx);
  }
  final double bend;
  late final Offset dir, top;

  Offset along(double d, [double side = 0]) => _elbow + dir * d + top * side;

  /// Un muscle : un fuseau entre ses deux tendons, d'autant plus gros qu'il est contracté ; [up] : du côté du dessus.
  (Offset, Offset, Offset, Offset, Offset, double) muscle(
    Offset a,
    Offset b,
    double thick, {
    required bool up,
  }) {
    final a2 = Offset.lerp(a, b, 0.16)!, b2 = Offset.lerp(a, b, 0.8)!;
    final u = (b2 - a2) / (b2 - a2).distance;
    final n = up ? Offset(u.dy, -u.dx) : Offset(-u.dy, u.dx);
    return (a, a2, b2, b, n, thick);
  }

  // Le biceps part de l'épaule, au-dessus de l'humérus, et tire sur l'avant-bras juste après le coude.
  late final biceps = muscle(
    const Offset(19, 51.4),
    along(6, 1.6),
    3 + 4 * bend,
    up: true,
  );
  // Le triceps part de l'épaule, sous l'humérus, et tire sur la pointe du coude, derrière lui.
  late final triceps = muscle(
    const Offset(19, 56.6),
    along(-3.2, -1.4),
    2.6 + 3.4 * (1 - bend),
    up: false,
  );
}

Path _belly(
  (Offset, Offset, Offset, Offset, Offset, double) m,
  Offset Function(Offset) p,
) {
  final (_, a2, b2, _, n, thick) = m;
  final mid = (a2 + b2) / 2;
  final c1 = p(mid + n * 2 * thick), c2 = p(mid - n * 0.8);
  return Path()
    ..moveTo(p(a2).dx, p(a2).dy)
    ..quadraticBezierTo(c1.dx, c1.dy, p(b2).dx, p(b2).dy)
    ..quadraticBezierTo(c2.dx, c2.dy, p(a2).dx, p(a2).dy)
    ..close();
}

/// Les parties du bras, chacune une zone à toucher.
Map<String, List<Path>> armPieces(Size s, {double bend = armRestBend}) {
  final (k, o) = armFrame(s);
  Offset p(Offset u) => o + u * k;
  final arm = _Arm(bend);
  Path bone(List<(Offset, double)> pts) =>
      limbPath([for (final (c, r) in pts) (p(c), r * k)]);
  return {
    'biceps': [_belly(arm.biceps, p)],
    'triceps': [_belly(arm.triceps, p)],
    'humerus': [
      bone([
        (const Offset(17, 54), 1.9),
        (const Offset(35, 54), 1.1),
        (const Offset(50.3, 54), 2.0),
      ]),
    ],
    'avant-bras': [
      togetherPath([
        for (final side in [1.1, -1.1])
          bone([
            (arm.along(2, side), 1.0),
            (arm.along(17, side), 0.75),
            (arm.along(30, side), 0.85),
          ]),
      ]),
    ],
    'coude': [
      Path()..addOval(Rect.fromCircle(center: p(_elbow), radius: 2.3 * k)),
    ],
  };
}

/// Un point sûr sur chaque partie : la croix d'une partie essayée, et le toucher des tests.
Map<String, List<Offset>> armAnchors(Size s, {double bend = armRestBend}) {
  final (k, o) = armFrame(s);
  Offset p(Offset u) => o + u * k;
  final arm = _Arm(bend);
  Offset belly((Offset, Offset, Offset, Offset, Offset, double) m) {
    final (_, a2, b2, _, n, thick) = m;
    return p((a2 + b2) / 2 + n * thick * 0.5);
  }

  return {
    'biceps': [belly(arm.biceps)],
    'triceps': [belly(arm.triceps)],
    'humerus': [p(const Offset(33, 54))],
    'avant-bras': [p(arm.along(17, 1.1))],
    'coude': [p(_elbow)],
  };
}

/// La partie du bras touchée en [p], null à côté : le coude d'abord tout contre lui, puis ce qui est touché exactement,
/// puis le coude dans un rond de 48 dp, puis une partie un peu à côté.
String? armHit(Size size, Offset p, {double bend = armRestBend}) {
  final pieces = armPieces(size, bend: bend),
      elbow = armAnchors(size, bend: bend)['coude']!.first;
  final (k, _) = armFrame(size);
  final d = (p - elbow).distance;
  if (d <= min(24, 3.2 * k)) return 'coude';
  const order = ['biceps', 'triceps', 'avant-bras', 'humerus'];
  final exact = order.where((n) => pieces[n]!.first.contains(p)).firstOrNull;
  if (exact != null) return exact;
  if (d <= 24) return 'coude';
  for (final n in order) {
    final b = pieces[n]!.first.getBounds();
    final grow = max(
      0.0,
      (48 - min(b.width, b.height)) / 2,
    ).clamp(0.0, 3.6 * k);
    if (b.inflate(grow).contains(p)) return n;
  }
  return null;
}

/// Le bras dessiné : la peau qui suit les muscles, les muscles rouges, les os ivoire, le coude en anneau.
void paintArm(
  Canvas canvas,
  Size size,
  double bend,
  Set<String> tried,
  String? target, {
  List<String> shown = const [],
}) {
  final pieces = armPieces(size, bend: bend),
      anchors = armAnchors(size, bend: bend);
  final (k, o) = armFrame(size);
  Offset p(Offset u) => o + u * k;
  final arm = _Arm(bend);
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = max(1.2, w * k);
  Color edge(Color c) => Color.lerp(c, Colors.black, 0.45)!;
  const grey = Color(0xFFBFC7C1), ink = Color(0xFF1B211D);
  const skin = Color(0xFFF2DCC8),
      skinEdge = Color(0xFFC29A7A),
      muscleRed = Color(0xFFC8453C),
      bone = Color(0xFFF7F0DE);
  Color colorOf(String n, Color c) => tried.contains(n) ? grey : c;

  // La peau : l'épaule, le haut du bras, l'avant-bras, la main fermée ; elle gonfle avec les muscles.
  final shoulder = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(p(const Offset(2, 38)), p(const Offset(20, 74))),
        Radius.circular(8 * k),
      ),
    );
  final upper = limbPath([
    (p(const Offset(16, 54)), 8.4 * k),
    (p(_elbow), 6.8 * k),
  ]);
  final fore = limbPath([(p(_elbow), 6.8 * k), (p(arm.along(31)), 4.6 * k)]);
  final hand = Path()
    ..addOval(Rect.fromCircle(center: p(arm.along(36)), radius: 5.2 * k));
  final bellies = [pieces['biceps']!.first, pieces['triceps']!.first];
  for (final s in [shoulder, upper, fore, hand]) {
    canvas.drawPath(s, stroke(skinEdge, 0.8));
  }
  for (final b in bellies) {
    canvas.drawPath(b, stroke(skinEdge, 4.2));
  }
  for (final s in [shoulder, upper, fore, hand]) {
    canvas.drawPath(s, Paint()..color = skin);
  }
  for (final b in bellies) {
    canvas.drawPath(b, stroke(skin, 3.4));
  }
  // Les doigts repliés de la main.
  for (var i = 0; i < 3; i++) {
    final c = arm.along(35 + 1.6 * i, 2.2);
    canvas.drawArc(
      Rect.fromCircle(center: p(c), radius: 1.3 * k),
      0,
      pi,
      false,
      stroke(skinEdge, 0.3),
    );
  }

  void halo(Path path) => canvas.drawPath(
    path,
    Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (3.2 * k).clamp(6.0, 14.0),
  );

  // Les os, sous les muscles.
  for (final n in ['humerus', 'avant-bras']) {
    final path = pieces[n]!.first, c = colorOf(n, bone);
    if (n == target || shown.contains(n)) halo(path);
    canvas
      ..drawPath(path, stroke(edge(c), 0.5))
      ..drawPath(path, Paint()..color = c);
  }
  // Les muscles et leurs tendons ; des stries dans le sens du muscle.
  for (final (n, m) in [('biceps', arm.biceps), ('triceps', arm.triceps)]) {
    final path = pieces[n]!.first, c = colorOf(n, muscleRed);
    final (a, a2, b2, b, _, _) = m;
    if (n == target || shown.contains(n)) halo(path);
    for (final (from, to) in [(a, a2), (b2, b)]) {
      canvas
        ..drawLine(p(from), p(to), stroke(const Color(0xFFB07A6E), 0.75))
        ..drawLine(p(from), p(to), stroke(const Color(0xFFFBEAE6), 0.4));
    }
    canvas
      ..drawPath(path, stroke(edge(c), 0.5))
      ..drawPath(path, Paint()..color = c);
    canvas.save();
    canvas.clipPath(path);
    final (_, _, _, _, nn, thick) = m;
    for (final f in [0.25, 0.5, 0.75]) {
      final off = nn * thick * f;
      canvas.drawLine(
        p(a2 + off),
        p(b2 + off),
        stroke(Color.lerp(c, Colors.white, 0.25)!, 0.2),
      );
    }
    canvas.restore();
  }
  // Le coude : un anneau (la forme, pas la couleur seule).
  final elbow = p(_elbow);
  if (target == 'coude' || shown.contains('coude')) {
    canvas.drawCircle(elbow, 2.3 * k + 7, Paint()..color = gold);
  }
  canvas
    ..drawCircle(
      elbow,
      2.3 * k,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    )
    ..drawCircle(
      elbow,
      2.3 * k,
      stroke(tried.contains('coude') ? grey : const Color(0xFF1E8C7E), 0.5),
    );

  // Une double flèche au bout de la main : on peut la faire monter et descendre avec le doigt.
  final tip = p(arm.along(43.5)), side = Offset(arm.top.dx, arm.top.dy);
  final cue = stroke(const Color(0xFF1E8C7E), 0.45);
  for (final s in [1.0, -1.0]) {
    final end = tip + side * s * 4 * k;
    canvas
      ..drawLine(tip, end, cue)
      ..drawLine(
        end,
        end - side * s * 1.4 * k + Offset(arm.dir.dx, arm.dir.dy) * 1.2 * k,
        cue,
      )
      ..drawLine(
        end,
        end - side * s * 1.4 * k - Offset(arm.dir.dx, arm.dir.dy) * 1.2 * k,
        cue,
      );
  }

  // Partie déjà essayée : une croix en plus du gris.
  for (final n in tried) {
    final cross = Paint()
      ..color = ink
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    for (final c in anchors[n] ?? const <Offset>[]) {
      final r = 1.4 * k;
      canvas
        ..drawLine(c + Offset(-r, -r), c + Offset(r, r), cross)
        ..drawLine(c + Offset(r, -r), c + Offset(-r, r), cross);
    }
  }
}
