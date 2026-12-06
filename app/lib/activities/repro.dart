import 'dart:math';

import 'package:flutter/material.dart';

import '../ui/theme.dart';
import 'explore.dart';

/// Les appareils reproducteurs (ADR 0106), dessinés par l'app comme sur une planche de manuel : organes seuls, de face,
/// sans silhouette. Programme de CM2 2026 (cycle 3, annexe 2, « Puberté et reproduction humaine ») : « nommer les
/// organes reproducteurs et les associer à leur fonction » ; trajet de l'ovule et des spermatozoïdes jusqu'à la
/// fécondation ; lieu de la gestation ; règles. La leçon montre les deux appareils côte à côte : c'est elle qui fixe
/// le sexe montré (ADR 0100). Schéma simplifié : ni épididyme, ni vésicules séminales ; la vessie est dessinée pâle,
/// pour situer l'urètre, sans être à toucher.

const reproParts = {
  'ovaires': 'les ovaires',
  'trompes': "les trompes de l'utérus",
  'uterus': "l'utérus",
  'vagin': 'le vagin',
  'testicules': 'les testicules',
  'spermiductes': 'les spermiductes',
  'prostate': 'la prostate',
  'penis': 'le pénis',
};

/// L'échelle et l'origine : le dessin tient dans 100 × 62 unités (la femme à gauche, l'homme à droite), centré.
(double, Offset) reproFrame(Size s) {
  final k = min(s.width / 100, s.height / 62);
  return (k, Offset((s.width - 100 * k) / 2, (s.height - 62 * k) / 2));
}

const _tube = [(19.6, 17.0), (13.0, 14.0), (8.4, 16.6), (7.2, 21.6)];
const _duct = [
  (69.2, 48.6),
  (66.6, 40.0),
  (64.2, 30.0),
  (65.6, 21.6),
  (70.0, 19.2),
  (72.4, 23.6),
  (73.8, 31.0),
];

/// Les parties, chacune une zone à toucher (un morceau par côté pour ce qui est en double).
Map<String, List<Path>> reproPieces(Size s) {
  final (k, o) = reproFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Path oval(double x, double y, double rx, double ry) => Path()
    ..addOval(
      Rect.fromCenter(center: p(x, y), width: 2 * rx * k, height: 2 * ry * k),
    );
  Path line(
    List<(double, double)> pts,
    double r, {
    bool mirror = false,
    double axis = 0,
  }) => limbPath([
    for (final (x, y) in pts) (p(mirror ? 2 * axis - x : x, y), r * k),
  ]);
  final uterus = Path()
    ..moveTo(p(19, 16).dx, p(19, 16).dy)
    ..quadraticBezierTo(
      p(25, 10.4).dx,
      p(25, 10.4).dy,
      p(31, 16).dx,
      p(31, 16).dy,
    )
    ..quadraticBezierTo(
      p(31.6, 24).dx,
      p(31.6, 24).dy,
      p(27.4, 30.2).dx,
      p(27.4, 30.2).dy,
    )
    ..lineTo(p(26.6, 34).dx, p(26.6, 34).dy)
    ..lineTo(p(23.4, 34).dx, p(23.4, 34).dy)
    ..lineTo(p(22.6, 30.2).dx, p(22.6, 30.2).dy)
    ..quadraticBezierTo(
      p(18.4, 24).dx,
      p(18.4, 24).dy,
      p(19, 16).dx,
      p(19, 16).dy,
    )
    ..close();
  return {
    'ovaires': [oval(10.4, 24.6, 2.9, 2), oval(39.6, 24.6, 2.9, 2)],
    'trompes': [line(_tube, 0.95), line(_tube, 0.95, mirror: true, axis: 25)],
    'uterus': [uterus],
    'vagin': [
      line([(25, 33.4), (25, 40), (25, 47)], 2.3),
    ],
    'testicules': [oval(69.4, 52.4, 3, 3.8), oval(80.6, 52.4, 3, 3.8)],
    'spermiductes': [
      line(_duct, 0.8),
      line(_duct, 0.8, mirror: true, axis: 75),
    ],
    'prostate': [oval(75, 33, 3.6, 2.4)],
    'penis': [
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromPoints(p(72.6, 39), p(77.4, 55.6)),
          Radius.circular(2.4 * k),
        ),
      ),
    ],
  };
}

/// Un point sûr sur chaque partie : la croix d'une partie essayée, et le toucher des tests.
Map<String, List<Offset>> reproAnchors(Size s) {
  final (k, o) = reproFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  return {
    'ovaires': [p(10.4, 24.6), p(39.6, 24.6)],
    'trompes': [p(13, 14.1), p(37, 14.1)],
    'uterus': [p(25, 20.6)],
    'vagin': [p(25, 41.6)],
    'testicules': [p(68.6, 53), p(81.4, 53)],
    'spermiductes': [p(64.4, 30.4), p(85.6, 30.4)],
    'prostate': [p(75, 33)],
    'penis': [p(75, 47)],
  };
}

/// La partie touchée en [p], null à côté : ce qui est touché exactement, puis une partie un peu à côté (zone d'au
/// moins 48 dp), les petites d'abord.
String? reproHit(Size size, Offset p) {
  final pieces = reproPieces(size);
  final (k, _) = reproFrame(size);
  const order = [
    'ovaires',
    'prostate',
    'testicules',
    'trompes',
    'spermiductes',
    'vagin',
    'penis',
    'uterus',
  ];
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

const _grey = Color(0xFFBFC7C1), _ink = Color(0xFF1B211D);

/// Les deux planches. [captions] : « Femme » et « Homme », écrits au-dessus (traduits par l'appelant).
void paintRepro(
  Canvas canvas,
  Size size,
  Set<String> tried,
  String? target, {
  List<String> shown = const [],
  (String, String) captions = ('Femme', 'Homme'),
}) {
  final pieces = reproPieces(size), anchors = reproAnchors(size);
  final (k, o) = reproFrame(size);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Paint stroke(Color c, [double w = 0.4]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = max(1.2, w * k);
  Color edge(Color c) => Color.lerp(c, Colors.black, 0.4)!;
  Color colorOf(String n, Color c) => tried.contains(n) ? _grey : c;
  void part(String n, Color c) {
    final col = colorOf(n, c);
    for (final piece in pieces[n]!) {
      canvas
        ..drawPath(piece, stroke(edge(col), 0.45))
        ..drawPath(piece, Paint()..color = col);
    }
  }

  // Les titres des deux planches, et un trait qui les sépare.
  for (final (x, text) in [(25.0, captions.$1), (75.0, captions.$2)]) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _ink,
          fontSize: max(14, 3.6 * k),
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, p(x, 3.2) - Offset(tp.width / 2, tp.height / 2));
  }
  canvas.drawLine(p(50, 8), p(50, 58), stroke(const Color(0x331B211D), 0.3));

  // La femme : les trompes et les ovaires, l'utérus et sa paroi interne, le vagin.
  part('vagin', const Color(0xFFEF9A9A));
  part('trompes', const Color(0xFFF4A6B0));
  part('uterus', const Color(0xFFE57373));
  // La paroi interne de l'utérus (celle qui s'épaissit puis se détruit en partie : les règles), plus claire.
  final lining = Path()
    ..moveTo(p(21.4, 17.6).dx, p(21.4, 17.6).dy)
    ..quadraticBezierTo(
      p(25, 15.6).dx,
      p(25, 15.6).dy,
      p(28.6, 17.6).dx,
      p(28.6, 17.6).dy,
    )
    ..quadraticBezierTo(
      p(27.4, 24).dx,
      p(27.4, 24).dy,
      p(25, 31).dx,
      p(25, 31).dy,
    )
    ..quadraticBezierTo(
      p(22.6, 24).dx,
      p(22.6, 24).dy,
      p(21.4, 17.6).dx,
      p(21.4, 17.6).dy,
    )
    ..close();
  canvas.drawPath(
    lining,
    Paint()
      ..color = tried.contains('uterus')
          ? const Color(0xFFDDE2DF)
          : const Color(0xFFF8C4CF),
  );
  // Les franges au bout des trompes, tournées vers l'ovaire.
  for (final sx in [-1.0, 1.0]) {
    final end = p(25 + (25 - 7.2) * sx, 21.6);
    for (final a in [-0.5, 0.0, 0.5]) {
      canvas.drawLine(
        end,
        end + Offset(sin(a) * 1.6 * k * -sx, cos(a) * 1.6 * k),
        stroke(edge(colorOf('trompes', const Color(0xFFF4A6B0))), 0.35),
      );
    }
  }
  part('ovaires', const Color(0xFFF6C177));

  // L'homme : la vessie pâle (pas à toucher), les spermiductes, la prostate, les bourses, les testicules, le pénis.
  canvas
    ..drawOval(
      Rect.fromCenter(center: p(75, 24.6), width: 11 * k, height: 9 * k),
      Paint()..color = const Color(0xFFFFF6C8),
    )
    ..drawOval(
      Rect.fromCenter(center: p(75, 24.6), width: 11 * k, height: 9 * k),
      stroke(const Color(0xFFCDBF7A), 0.3),
    );
  part('spermiductes', const Color(0xFF7986CB));
  part('prostate', const Color(0xFFB98A5E));
  final scrotum = RRect.fromRectAndRadius(
    Rect.fromPoints(p(65.2, 46.6), p(84.8, 58)),
    Radius.circular(5.6 * k),
  );
  canvas
    ..drawRRect(scrotum, Paint()..color = const Color(0xFFF3D9CF))
    ..drawRRect(scrotum, stroke(const Color(0xFFC9A090), 0.35));
  part('testicules', const Color(0xFFE8B4C8));
  part('penis', const Color(0xFFE6A6A0));
  // L'urètre : de la vessie, à travers la prostate, jusqu'au bout du pénis.
  canvas.drawLine(
    p(75, 29),
    p(75, 55.2),
    stroke(edge(colorOf('penis', const Color(0xFFE6A6A0))), 0.3),
  );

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
            ..strokeWidth = (2.4 * k).clamp(8.0, 14.0),
        )
        ..restore();
    }
  }
  // Partie déjà essayée : une croix en plus du gris (jamais la couleur seule).
  final cross = Paint()
    ..color = _ink
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  for (final n in tried) {
    for (final c in anchors[n] ?? const <Offset>[]) {
      final r = 1.1 * k;
      canvas
        ..drawLine(c + Offset(-r, -r), c + Offset(r, r), cross)
        ..drawLine(c + Offset(r, -r), c + Offset(-r, r), cross);
    }
  }
}
