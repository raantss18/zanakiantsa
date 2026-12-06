import 'dart:math';

import 'package:flutter/material.dart';

import '../ui/theme.dart';
import 'explore.dart';

/// Le visage des cinq sens (ADR 0104), dessiné par l'app. Programme de maternelle 2025 : « associer les yeux et la vue,
/// le nez et l'odorat, la langue et le goût, la peau et le toucher, l'oreille et l'audition ». Un grand visage de face,
/// la langue tirée (elle se voit et se touche), les deux mains levées de chaque côté. Mêmes couleurs que le corps
/// (ADR 0099) ; une fille si l'enfant est une fille (ADR 0100).

const faceParts = {
  'yeux': 'les yeux',
  'oreilles': 'les oreilles',
  'nez': 'le nez',
  'langue': 'la langue',
  'mains': 'les mains',
};

/// L'échelle et l'origine : le dessin (100 × 92 unités) et une marge en bas, centrés.
(double, Offset) faceFrame(Size s) {
  final k = min(s.width / 100, s.height / 96);
  return (k, Offset((s.width - 100 * k) / 2, (s.height - 96 * k) / 2));
}

/// Les parties du visage, chacune une zone à toucher (un morceau par côté pour ce qui est en double).
Map<String, List<Path>> facePieces(Size s) {
  final (k, o) = faceFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Path oval(double x, double y, double rx, double ry) => Path()
    ..addOval(
      Rect.fromCenter(center: p(x, y), width: 2 * rx * k, height: 2 * ry * k),
    );
  Path hand(double sx) {
    final x = 50 + 38 * sx;
    return togetherPath([
      oval(x, 66, 6, 6.6),
      // Quatre doigts vers le haut et le pouce vers le visage.
      for (final (dx, top) in [
        (-4.2, 53.6),
        (-1.4, 52.0),
        (1.4, 52.4),
        (4.2, 54.6),
      ])
        limbPath([(p(x + dx, 63), 1.35 * k), (p(x + dx, top), 1.3 * k)]),
      limbPath([
        (p(x - 4.6 * sx, 67), 1.5 * k),
        (p(x - 9 * sx, 61.6), 1.4 * k),
      ]),
    ]);
  }

  return {
    'yeux': [oval(40, 37, 5.2, 3.6), oval(60, 37, 5.2, 3.6)],
    'oreilles': [oval(26.6, 42, 3.8, 6.4), oval(73.4, 42, 3.8, 6.4)],
    'nez': [
      Path()
        ..moveTo(p(50, 38).dx, p(50, 38).dy)
        ..quadraticBezierTo(
          p(52, 45).dx,
          p(52, 45).dy,
          p(54.6, 49).dx,
          p(54.6, 49).dy,
        )
        ..quadraticBezierTo(
          p(55, 51.6).dx,
          p(55, 51.6).dy,
          p(50, 51.6).dx,
          p(50, 51.6).dy,
        )
        ..quadraticBezierTo(
          p(45, 51.6).dx,
          p(45, 51.6).dy,
          p(45.4, 49).dx,
          p(45.4, 49).dy,
        )
        ..quadraticBezierTo(
          p(48, 45).dx,
          p(48, 45).dy,
          p(50, 38).dx,
          p(50, 38).dy,
        )
        ..close(),
    ],
    'langue': [oval(50, 60.6, 4.4, 3.8)],
    'mains': [hand(-1), hand(1)],
  };
}

/// Un point sûr sur chaque partie : la croix d'une partie essayée, et le toucher des tests.
Map<String, List<Offset>> faceAnchors(Size s) {
  final (k, o) = faceFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  return {
    'yeux': [p(40, 37), p(60, 37)],
    'oreilles': [p(26.6, 42), p(73.4, 42)],
    'nez': [p(50, 48)],
    'langue': [p(50, 61.2)],
    'mains': [p(12, 66), p(88, 66)],
  };
}

/// La partie touchée en [p], null à côté : ce qui est touché exactement, puis une partie un peu à côté (zone d'au
/// moins 48 dp), les petites d'abord.
String? faceHit(Size size, Offset p) {
  final pieces = facePieces(size);
  final (k, _) = faceFrame(size);
  const order = ['langue', 'nez', 'yeux', 'oreilles', 'mains'];
  final exact = order
      .where((n) => pieces[n]!.any((piece) => piece.contains(p)))
      .firstOrNull;
  if (exact != null) return exact;
  for (final n in order) {
    for (final piece in pieces[n]!) {
      final b = piece.getBounds();
      final grow = max(
        0.0,
        (48 - min(b.width, b.height)) / 2,
      ).clamp(0.0, 3.6 * k);
      if (b.inflate(grow).contains(p)) return n;
    }
  }
  return null;
}

const _skin = Color(0xFFD9A273),
    _hair = Color(0xFF2E1F17),
    _grey = Color(0xFFBFC7C1),
    _ink = Color(0xFF1B211D);

/// Le visage dessiné. [tried] : parties déjà essayées (grises et barrées) ; [target] et [shown] : anneau doré.
void paintFace(
  Canvas canvas,
  Size size,
  Set<String> tried,
  String? target, {
  bool girl = false,
  List<String> shown = const [],
}) {
  final pieces = facePieces(size), anchors = faceAnchors(size);
  final (k, o) = faceFrame(size);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Rect box(double x, double y, double rx, double ry) =>
      Rect.fromCenter(center: p(x, y), width: 2 * rx * k, height: 2 * ry * k);
  Paint stroke(Color c, [double w = 0.5]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = max(1.2, w * k);
  Color edge(Color c) => Color.lerp(c, Colors.black, 0.4)!;
  Color colorOf(String n, Color c) => tried.contains(n) ? _grey : c;
  final shirt = girl ? const Color(0xFF8E44AD) : const Color(0xFF3D8BD4);
  void fill(Path path, Color c) => canvas
    ..drawPath(path, stroke(edge(c), 0.6))
    ..drawPath(path, Paint()..color = c);

  // Les cheveux longs d'une fille passent derrière la tête et les épaules.
  if (girl) {
    fill(
      Path()..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromPoints(p(24, 14), p(76, 76)),
          topLeft: Radius.circular(26 * k),
          topRight: Radius.circular(26 * k),
          bottomLeft: Radius.circular(6 * k),
          bottomRight: Radius.circular(6 * k),
        ),
      ),
      _hair,
    );
  }
  // Le maillot, le cou, les bras levés (la peau des bras n'est pas une partie à toucher : les mains le sont).
  fill(
    Path()..addRRect(
      RRect.fromRectAndCorners(
        Rect.fromPoints(p(18, 78), p(82, 92)),
        topLeft: Radius.circular(10 * k),
        topRight: Radius.circular(10 * k),
      ),
    ),
    shirt,
  );
  for (final sx in [-1.0, 1.0]) {
    fill(
      limbPath([
        (p(50 + 30 * sx, 86), 4 * k),
        (p(50 + 36 * sx, 76), 3.4 * k),
        (p(50 + 38 * sx, 68), 3 * k),
      ]),
      _skin,
    );
  }
  fill(Path()..addRect(Rect.fromPoints(p(43, 62), p(57, 80))), _skin);
  // Les oreilles, puis la tête par-dessus leur bord.
  final ears = colorOf('oreilles', _skin);
  for (final e in pieces['oreilles']!) {
    fill(e, ears);
  }
  for (final sx in [-1.0, 1.0]) {
    canvas.drawArc(
      box(50 + 23.6 * sx, 42, 1.8, 3.6),
      sx < 0 ? pi / 2 : -pi / 2,
      pi,
      false,
      stroke(edge(ears), 0.45),
    );
  }
  fill(Path()..addOval(box(50, 40, 22, 26)), _skin);
  // Les cheveux du dessus.
  final top = Path()
    ..moveTo(p(28.4, 34).dx, p(28.4, 34).dy)
    ..cubicTo(
      p(27, 8).dx,
      p(27, 8).dy,
      p(73, 8).dx,
      p(73, 8).dy,
      p(71.6, 34).dx,
      p(71.6, 34).dy,
    )
    ..quadraticBezierTo(p(62, 22).dx, p(62, 22).dy, p(44, 24).dx, p(44, 24).dy)
    ..quadraticBezierTo(
      p(34, 25).dx,
      p(34, 25).dy,
      p(28.4, 34).dx,
      p(28.4, 34).dy,
    )
    ..close();
  fill(top, _hair);
  // Les sourcils (pas à toucher).
  for (final sx in [-1.0, 1.0]) {
    canvas.drawArc(
      box(50 + 10 * sx, 32, 5, 2.2),
      pi + 0.4,
      pi - 0.8,
      false,
      stroke(_hair, 1.1),
    );
  }
  // Les yeux : le blanc, l'iris, la pupille, un reflet.
  final eyes = colorOf('yeux', Colors.white);
  for (final sx in [-1.0, 1.0]) {
    final c = p(50 + 10 * sx, 37);
    canvas
      ..drawOval(box(50 + 10 * sx, 37, 5.2, 3.6), Paint()..color = eyes)
      ..drawCircle(
        c,
        2.5 * k,
        Paint()
          ..color = tried.contains('yeux') ? _grey : const Color(0xFF5A3A22),
      )
      ..drawCircle(c, 1.2 * k, Paint()..color = _ink)
      ..drawCircle(
        c + Offset(0.7, -0.7) * k,
        0.45 * k,
        Paint()..color = Colors.white,
      )
      ..drawOval(box(50 + 10 * sx, 37, 5.2, 3.6), stroke(_ink, 0.5));
  }
  // Le nez, un peu plus foncé que la peau, et ses narines.
  final nose = colorOf('nez', Color.lerp(_skin, Colors.black, 0.1)!);
  fill(pieces['nez']!.first, nose);
  for (final sx in [-1.0, 1.0]) {
    canvas.drawOval(
      box(50 + 2 * sx, 50.2, 1, 0.6),
      Paint()..color = edge(nose),
    );
  }
  // La bouche ouverte, puis la langue tirée par-dessus la lèvre du bas.
  canvas
    ..drawOval(
      box(50, 57.4, 7.4, 3.6),
      Paint()..color = const Color(0xFF6B1F2A),
    )
    ..drawOval(box(50, 57.4, 7.4, 3.6), stroke(const Color(0xFF8C2F39), 0.7));
  final tongue = colorOf('langue', const Color(0xFFF06C8C));
  fill(pieces['langue']!.first, tongue);
  canvas.drawLine(
    p(50, 58.6),
    p(50, 62.4),
    stroke(edge(tongue).withValues(alpha: 0.6), 0.4),
  );
  // Les mains levées, les doigts séparés.
  final hands = colorOf('mains', _skin);
  for (final h in pieces['mains']!) {
    canvas.drawPath(h, stroke(edge(hands), 0.7));
  }
  for (final h in pieces['mains']!) {
    canvas.drawPath(h, Paint()..color = hands);
  }

  // La partie montrée : un anneau doré autour d'elle, découpé à son contour (ADR 0103).
  for (final n in {?target, ...shown}) {
    for (final piece in pieces[n] ?? const <Path>[]) {
      canvas
        ..save()
        ..clipPath(
          Path.combine(
            PathOperation.difference,
            Path()..addRect(Offset.zero & size),
            piece,
          ),
        )
        ..drawPath(
          piece,
          Paint()
            ..color = gold
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = (3 * k).clamp(8.0, 14.0),
        )
        ..restore();
    }
  }
  // Partie déjà essayée : une croix en plus du gris (jamais la couleur seule).
  final cross = Paint()
    ..color = _ink
    ..strokeWidth = 3.5
    ..strokeCap = StrokeCap.round;
  for (final n in tried) {
    for (final c in anchors[n] ?? const <Offset>[]) {
      final r = 1.6 * k;
      canvas
        ..drawLine(c + Offset(-r, -r), c + Offset(r, r), cross)
        ..drawLine(c + Offset(r, -r), c + Offset(-r, r), cross);
    }
  }
}
