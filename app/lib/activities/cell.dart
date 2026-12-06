import 'dart:math';

import 'package:flutter/material.dart';

/// La cellule vue au microscope (ADR 0104), dessinée par l'app pour les questions de 6e (« identifier la cellule comme
/// l'unité structurale commune à tous les êtres vivants »). Schéma simplifié, sans légende (les questions demandent
/// les noms) : la membrane qui entoure, le cytoplasme, le noyau ; la paroi, la vacuole et les chloroplastes chez la
/// cellule végétale ; pas de noyau chez la bactérie (son ADN est libre dans le cytoplasme).
///
/// [sorte] : `animale`, `vegetale`, `bacterie`, ou `deux` (animale et végétale côte à côte, pour comparer).
class CellPainter extends CustomPainter {
  CellPainter(this.sorte);
  final String sorte;

  static const sortes = {'animale', 'vegetale', 'bacterie', 'deux'};

  /// Proportions de la zone de dessin (largeur / hauteur).
  static double aspectOf(String sorte) => sorte == 'deux' ? 2.3 : 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    if (sorte == 'deux') {
      final w = size.width / 2;
      _animal(canvas, Rect.fromLTWH(0, 0, w, size.height).deflate(6));
      _plant(canvas, Rect.fromLTWH(w, 0, w, size.height).deflate(6));
    } else if (sorte == 'vegetale') {
      _plant(canvas, (Offset.zero & size).deflate(6));
    } else if (sorte == 'bacterie') {
      _bacterium(canvas, (Offset.zero & size).deflate(6));
    } else {
      _animal(canvas, (Offset.zero & size).deflate(6));
    }
  }

  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  /// Une forme ronde un peu irrégulière, comme une cellule de la joue.
  static Path _blob(Offset c, double rx, double ry) => Path()
    ..addPolygon([
      for (var i = 0; i < 72; i++)
        () {
          final a = 2 * pi * i / 72,
              wob = 1 + 0.06 * sin(3 * a) + 0.035 * cos(5 * a + 1);
          return c + Offset(rx * wob * cos(a), ry * wob * sin(a));
        }(),
    ], true);

  /// Quelques petits grains dans le cytoplasme (sans nom : ce n'est pas demandé à ce niveau).
  static void _grains(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    Color col, {
    Offset? avoid,
    double avoidR = 0,
  }) {
    final rnd = Random(7);
    final paint = Paint()..color = col;
    for (var i = 0; i < 14; i++) {
      final a = rnd.nextDouble() * 2 * pi, d = 0.25 + 0.6 * rnd.nextDouble();
      final at = c + Offset(rx * d * cos(a), ry * d * sin(a));
      if (avoid != null && (at - avoid).distance < avoidR) continue;
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 0.07 * rx, height: 0.045 * rx),
        paint,
      );
    }
  }

  static void _nucleus(Canvas canvas, Offset c, double r) {
    canvas
      ..drawCircle(c, r, Paint()..color = const Color(0xFFB39DDB))
      ..drawCircle(c, r, _stroke(const Color(0xFF5E35B1), max(1.5, r * 0.12)))
      ..drawCircle(
        c + Offset(r * 0.2, -r * 0.15),
        r * 0.32,
        Paint()..color = const Color(0xFF5E35B1),
      );
  }

  void _animal(Canvas canvas, Rect r) {
    final c = r.center,
        rx = min(r.width / 2, r.height * 0.62),
        ry = min(r.height / 2, rx * 0.8);
    final cell = _blob(c, rx, ry);
    canvas.drawPath(cell, Paint()..color = const Color(0xFFFCE4EC));
    final n = c + Offset(-rx * 0.12, ry * 0.05);
    _grains(
      canvas,
      c,
      rx,
      ry,
      const Color(0xFFE59AB0),
      avoid: n,
      avoidR: rx * 0.36,
    );
    _nucleus(canvas, n, rx * 0.24);
    canvas.drawPath(cell, _stroke(const Color(0xFFC2185B), max(2, rx * 0.04)));
  }

  void _plant(Canvas canvas, Rect r) {
    final w = min(r.width, r.height * 1.45), h = w / 1.45;
    final box = Rect.fromCenter(center: r.center, width: w, height: h);
    final wall = max(4.0, w * 0.05);
    // La paroi, épaisse et rigide, autour de la membrane.
    // Bord extérieur plus foncé : le vert de la paroi seul n'a que 2,5:1 sur le blanc (ADR 0107).
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(w * 0.08)),
        Paint()..color = const Color(0xFF7CB342),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(w * 0.08)),
        _stroke(const Color(0xFF558B2F), max(1.5, w * 0.012)),
      );
    final inside = RRect.fromRectAndRadius(
      box.deflate(wall),
      Radius.circular(w * 0.06),
    );
    canvas
      ..drawRRect(inside, Paint()..color = const Color(0xFFEFF7E1))
      ..drawRRect(
        inside,
        _stroke(const Color(0xFF33691E), max(1.5, w * 0.012)),
      );
    // La grande vacuole au milieu, le noyau poussé sur le côté, les chloroplastes le long du bord.
    final v = box.center + Offset(w * 0.06, 0);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: v, width: w * 0.5, height: h * 0.5),
          Radius.circular(h * 0.22),
        ),
        Paint()..color = const Color(0xFFD6ECF7),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: v, width: w * 0.5, height: h * 0.5),
          Radius.circular(h * 0.22),
        ),
        _stroke(const Color(0xFF4E7FA0), max(1.2, w * 0.008)),
      );
    _nucleus(canvas, box.centerLeft + Offset(w * 0.17, -h * 0.08), w * 0.085);
    final chloro = Paint()..color = const Color(0xFF2E7D32);
    final inner = box.deflate(wall + w * 0.05);
    for (final t in [0.12, 0.3, 0.5, 0.7, 0.88]) {
      for (final (y, dy) in [(inner.top, 0.0), (inner.bottom, 0.0)]) {
        final at = Offset(inner.left + inner.width * t, y + dy);
        if ((at - (box.centerLeft + Offset(w * 0.17, -h * 0.08))).distance <
            w * 0.13) {
          continue;
        }
        canvas.drawOval(
          Rect.fromCenter(center: at, width: w * 0.08, height: w * 0.045),
          chloro,
        );
      }
    }
    for (final y in [0.36, 0.64]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(inner.right, inner.top + inner.height * y),
          width: w * 0.045,
          height: w * 0.08,
        ),
        chloro,
      );
    }
  }

  void _bacterium(Canvas canvas, Rect r) {
    final w = min(r.width * 0.78, r.height * 2.2), h = w / 2.2;
    final box = Rect.fromCenter(
      center: r.center + Offset(-r.width * 0.06, 0),
      width: w,
      height: h,
    );
    // Le flagelle, une queue ondulée.
    final tail = Path()..moveTo(box.right - 2, box.center.dy);
    for (var i = 1; i <= 24; i++) {
      final x = box.right + i * (r.right - box.right) / 24;
      tail.lineTo(x, box.center.dy + sin(i * pi / 4) * h * 0.12);
    }
    canvas.drawPath(
      tail,
      _stroke(const Color(0xFF8D6E63), max(1.5, h * 0.035)),
    );
    final shape = RRect.fromRectAndRadius(box, Radius.circular(h / 2));
    canvas
      ..drawRRect(shape, Paint()..color = const Color(0xFFA1887F))
      ..drawRRect(
        shape.deflate(max(3, h * 0.07)),
        Paint()..color = const Color(0xFFFFF3C4),
      )
      ..drawRRect(
        shape.deflate(max(3, h * 0.07)),
        _stroke(const Color(0xFF6D4C41), max(1.2, h * 0.02)),
      );
    // L'ADN, une pelote libre dans le cytoplasme : pas de noyau autour.
    final dna = Path();
    for (var i = 0; i <= 80; i++) {
      final a = 2 * pi * i / 80;
      final at =
          box.center +
          Offset(
            cos(a) * w * 0.2 + sin(5 * a) * w * 0.04,
            sin(a) * h * 0.22 + cos(7 * a) * h * 0.06,
          );
      i == 0 ? dna.moveTo(at.dx, at.dy) : dna.lineTo(at.dx, at.dy);
    }
    canvas.drawPath(dna, _stroke(const Color(0xFF6A1B9A), max(1.5, h * 0.03)));
  }

  @override
  bool shouldRepaint(CellPainter old) => old.sorte != sorte;
}
