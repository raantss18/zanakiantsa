import 'dart:math';

import 'package:flutter/material.dart';

import '../ui/theme.dart';
import 'arm.dart';
import 'explore.dart';
import 'face.dart';
import 'repro.dart';

/// Sous la peau (ADR 0101), sur la silhouette du corps (ADR 0099), dessinés par l'app :
/// - le squelette : programme de CP 2026 (« nommer les principales articulations et quelques os associés du
///   squelette » ; articulations qui tournent : épaule, poignet, cheville… ; qui plient : coude, genou) ;
/// - les organes : CM1 (« localiser le cerveau ») et CM2 (« nommer et localiser les différents organes du système
///   digestif », le cœur et la circulation).
/// Schéma simplifié pour les enfants : ni trachée, ni sternum (la colonne reste visible à travers les côtes).

const skeletonParts = {
  'crane': 'le crâne',
  'colonne': 'la colonne vertébrale',
  'cotes': 'les côtes',
  'bassin': 'le bassin',
  'os-bras': 'les os du bras',
  'os-jambes': 'les os de la jambe',
  'epaule': "l'épaule",
  'coude': 'le coude',
  'poignet': 'le poignet',
  'hanche': 'la hanche',
  'genou': 'le genou',
  'cheville': 'la cheville',
};

const organParts = {
  'cerveau': 'le cerveau',
  'bouche': 'la bouche',
  'oesophage': "l'œsophage",
  'poumons': 'les poumons',
  'coeur': 'le cœur',
  'foie': 'le foie',
  'estomac': "l'estomac",
  'intestin-grele': "l'intestin grêle",
  'gros-intestin': 'le gros intestin',
};

/// Le système nerveux (ADR 0104) : programme de 4e, « centres nerveux, nerfs » ; les yeux, organe des sens qui
/// envoie ses messages au cerveau. Schéma de face simplifié : un nerf par membre, ni cervelet ni nerfs crâniens.
const nerveParts = {
  'cerveau': 'le cerveau',
  'moelle': 'la moelle épinière',
  'nerfs': 'les nerfs',
  'yeux': 'les yeux',
};

/// Les vues possibles (paramètre `vue` de l'activité `corps`) et leurs parties.
/// `bras` : le bras vu de côté, qu'on plie (ADR 0102, `arm.dart`) ; `visage` : les cinq sens (ADR 0104, `face.dart`) ;
/// `reproducteur` : les deux appareils côte à côte (ADR 0106, `repro.dart`).
const insideViews = {'squelette': skeletonParts, 'organes': organParts, 'nerveux': nerveParts, 'bras': armParts, 'visage': faceParts, 'reproducteur': reproParts};

/// Les articulations, à leur place (x, y dans le cadre du corps, ADR 0099) ; un côté, l'autre est en miroir.
const _jointsAt = [
  ('epaule', 12.4, 26.8),
  ('coude', 15.2, 39.4),
  ('poignet', 17.2, 51.4),
  ('hanche', 6.2, 56.6),
  ('genou', 5.5, 74.4),
  ('cheville', 5.3, 90.4),
];
final Set<String> skeletonJoints = {for (final (n, _, _) in _jointsAt) n};

/// Les morceaux de chaque partie : un par côté pour ce qui est en double (côtes, bras, poumons…).
Map<String, List<Path>> insidePieces(String vue, Size s, {double bend = armRestBend}) {
  if (vue == 'bras') return armPieces(s, bend: bend);
  if (vue == 'visage') return facePieces(s);
  if (vue == 'reproducteur') return reproPieces(s);
  final (k, o) = bodyFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Path oval(double x, double y, double rx, double ry) => Path()
    ..addOval(
      Rect.fromCenter(center: p(x, y), width: 2 * rx * k, height: 2 * ry * k),
    );
  Path bone(List<(double, double, double)> pts) =>
      limbPath([for (final (x, y, r) in pts) (p(x, y), r * k)]);
  List<Path> sides(Path Function(double sx) f) => [f(-1), f(1)];
  Path rrect(double x0, double y0, double x1, double y1, double r) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(p(x0, y0), p(x1, y1)),
        Radius.circular(r * k),
      ),
    );

  if (vue == 'squelette') {
    return {
      'crane': [oval(0, 8.6, 7, 7.6)],
      'colonne': [rrect(-1.4, 18.2, 1.4, 48.6, 0.6)],
      'cotes': sides((sx) => rrect(1.7 * sx, 25.2, 10.2 * sx, 46, 3)),
      'bassin': [
        togetherPath([
          oval(-5, 50.6, 4.4, 3.4),
          oval(5, 50.6, 4.4, 3.4),
          oval(0, 51, 2, 3),
          rrect(-6.4, 51, 6.4, 56.4, 2),
        ]),
      ],
      'os-bras': sides(
        (sx) => togetherPath([
          bone([
            (12.4 * sx, 26.8, 1.5),
            (13.8 * sx, 33, 0.75),
            (15.2 * sx, 39.4, 1.3),
          ]),
          bone([(14.5 * sx, 40.4, 0.65), (16.5 * sx, 50.8, 0.6)]),
          bone([(15.9 * sx, 40.0, 0.6), (17.9 * sx, 50.6, 0.55)]),
        ]),
      ),
      'os-jambes': sides(
        (sx) => togetherPath([
          bone([
            (6.2 * sx, 56.6, 1.7),
            (5.9 * sx, 65, 1.0),
            (5.5 * sx, 73.6, 1.8),
          ]),
          bone([
            (5.0 * sx, 75.4, 1.4),
            (5.1 * sx, 82, 0.85),
            (5.2 * sx, 89.6, 1.1),
          ]),
          bone([(7.1 * sx, 75.8, 0.55), (6.9 * sx, 89.4, 0.5)]),
        ]),
      ),
      for (final (n, x, y) in _jointsAt)
        n: sides((sx) => oval(x * sx, y, 1.6, 1.6)),
    };
  }
  if (vue == 'nerveux') {
    Path nerve(List<(double, double)> pts, double sx) => limbPath([for (final (x, y) in pts) (p(x * sx, y), 0.55 * k)]);
    return {
      'cerveau': [oval(0, 7, 6.4, 4.7)],
      'yeux': sides((sx) => oval(3.2 * sx, 13, 1.3, 1)),
      'moelle': [rrect(-0.9, 11, 0.9, 52, 0.9)],
      // Un nerf par membre, de la moelle jusqu'au bout des doigts et des pieds, et ses branches aux coudes et genoux.
      'nerfs': [
        for (final sx in [-1.0, 1.0]) ...[
          nerve([(0.9, 24), (8, 25.4), (12.4, 27.6), (14.4, 39.6), (16.8, 51.6), (17.6, 55)], sx),
          nerve([(0.9, 50), (4.4, 54.6), (5.6, 64), (5.2, 74.4), (5.0, 90.4), (6.6, 94.4)], sx),
        ],
      ],
    };
  }
  Path lung(double sx) {
    final path = Path()..moveTo(p(5.2 * sx, 25.6).dx, p(5.2 * sx, 25.6).dy);
    void quad(double cx, double cy, double x, double y) =>
        path.quadraticBezierTo(
          p(cx * sx, cy).dx,
          p(cx * sx, cy).dy,
          p(x * sx, y).dx,
          p(x * sx, y).dy,
        );
    final c1 = p(8.6 * sx, 26), c2 = p(9.6 * sx, 36), e = p(8.8 * sx, 43);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
    if (sx < 0) {
      // Le poumon droit de l'enfant (à gauche sur l'écran), le plus grand.
      quad(6, 41.4, 2.6, 42.6);
      path.lineTo(p(2.4 * sx, 29.6).dx, p(2.4 * sx, 29.6).dy);
    } else {
      // Le poumon gauche laisse sa place au cœur.
      quad(8, 42.2, 7.2, 42.4);
      quad(7.8, 35.5, 3.4, 31.8);
      path.lineTo(p(2.5, 29.6).dx, p(2.5, 29.6).dy);
    }
    quad(2.6, 26, 5.2, 25.6);
    return path..close();
  }

  Path shape(List<(double, double)> start, List<List<double>> quads) {
    final path = Path()
      ..moveTo(p(start[0].$1, start[0].$2).dx, p(start[0].$1, start[0].$2).dy);
    for (final q in quads) {
      if (q.length == 2) {
        path.lineTo(p(q[0], q[1]).dx, p(q[0], q[1]).dy);
      } else {
        path.quadraticBezierTo(
          p(q[0], q[1]).dx,
          p(q[0], q[1]).dy,
          p(q[2], q[3]).dx,
          p(q[2], q[3]).dy,
        );
      }
    }
    return path..close();
  }

  // Le cœur : un ovale penché, la pointe vers le bas et vers la gauche de l'enfant.
  final heart = Path()
    ..addPolygon([
      for (var i = 0; i < 48; i++)
        () {
          final a = 2 * pi * i / 48, x = 3.3 * cos(a), y = 3.9 * sin(a);
          const r = -0.45;
          return p(
            3.2 + x * cos(r) - y * sin(r),
            36.4 + x * sin(r) + y * cos(r),
          );
        }(),
    ], true);
  return {
    'cerveau': [oval(0, 7, 6.4, 4.7)],
    'bouche': [oval(0, 15.7, 2.2, 1)],
    'oesophage': [
      limbPath([
        (p(0, 17.2), 0.7 * k),
        (p(-0.6, 22), 0.7 * k),
        (p(-1, 29), 0.7 * k),
        (p(-0.9, 36.5), 0.72 * k),
        (p(1.2, 40.6), 0.75 * k),
        (p(3.6, 42.2), 0.8 * k),
      ]),
    ],
    'poumons': sides(lung),
    'coeur': [heart],
    'foie': [
      shape(
        [(-8.6, 43.8)],
        [
          [-3, 42.6, 3, 43.6],
          [1, 47, -2, 48.4],
          [-6, 50.8, -8.4, 49.6],
          [-9.2, 46.6, -8.6, 43.8],
        ],
      ),
    ],
    'estomac': [
      shape(
        [(3.4, 42)],
        [
          [6.4, 40.8, 8.2, 42.8],
          [8.8, 47.6, 6.2, 50.6],
          [3.4, 51.8, 1, 50.2],
          [1.2, 48.6],
          [3.6, 48.8, 4.6, 47.2],
          [5.2, 44.6, 3.4, 43.4],
        ],
      ),
    ],
    'intestin-grele': [oval(0, 57.6, 5.2, 3.2)],
    'gros-intestin': [
      limbPath([
        (p(-7.2, 60.6), 1.4 * k),
        (p(-7.4, 52.8), 1.45 * k),
        (p(0, 52.8), 1.45 * k),
        (p(7.4, 52.8), 1.45 * k),
        (p(7.2, 60.2), 1.35 * k),
        (p(3.6, 61.8), 1 * k),
        (p(1, 62.8), 0.8 * k),
      ]),
    ],
  };
}

/// Un point sûr sur chaque partie (un par côté pour ce qui est en double) : où poser la croix d'une partie déjà
/// essayée, et où toucher dans les tests.
Map<String, List<Offset>> insideAnchors(String vue, Size s, {double bend = armRestBend}) {
  if (vue == 'bras') return armAnchors(s, bend: bend);
  if (vue == 'visage') return faceAnchors(s);
  if (vue == 'reproducteur') return reproAnchors(s);
  final (k, o) = bodyFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  List<Offset> both(double x, double y) => [p(-x, y), p(x, y)];
  if (vue == 'squelette') {
    return {
      'crane': [p(0, 4.8)],
      'colonne': [p(0, 21.5)],
      'cotes': both(6.2, 31),
      'bassin': [p(0, 51)],
      'os-bras': both(13.8, 33),
      'os-jambes': both(5.9, 65),
      for (final (n, x, y) in _jointsAt) n: both(x, y),
    };
  }
  if (vue == 'nerveux') {
    return {
      'cerveau': [p(0, 6.5)],
      'yeux': both(3.2, 13),
      'moelle': [p(0, 36)],
      'nerfs': both(13.6, 34),
    };
  }
  return {
    'cerveau': [p(0, 6.5)],
    'bouche': [p(0, 15.7)],
    'oesophage': [p(-1, 30)],
    'poumons': [p(-6.5, 34), p(7.6, 30)],
    'coeur': [p(3.2, 36.4)],
    'foie': [p(-5.6, 46.4)],
    'estomac': [p(6.4, 46.4)],
    'intestin-grele': [p(0, 57.6)],
    'gros-intestin': [p(-7.4, 56.6), p(7.4, 56.6)],
  };
}

/// Les parties touchées d'abord quand plusieurs se recouvrent : les petites avant les grandes.
const _order = {
  'squelette': ['crane', 'bassin', 'colonne', 'cotes', 'os-bras', 'os-jambes'],
  'nerveux': ['yeux', 'moelle', 'cerveau', 'nerfs'],
  'organes': [
    'bouche',
    'oesophage',
    'coeur',
    'estomac',
    'foie',
    'cerveau',
    'poumons',
    'intestin-grele',
    'gros-intestin',
  ],
};

/// La partie touchée en [p], null à côté. Une articulation se touche dans un rond de 48 dp autour d'elle ; tout près
/// d'elle, elle passe avant l'os qui la porte. Une petite partie (bouche, œsophage) se touche aussi un peu à côté,
/// sans jamais prendre le toucher exact d'une autre partie.
String? insideHit(String vue, Size size, Offset p, {double bend = armRestBend}) {
  if (vue == 'bras') return armHit(size, p, bend: bend);
  if (vue == 'visage') return faceHit(size, p);
  if (vue == 'reproducteur') return reproHit(size, p);
  final pieces = insidePieces(vue, size), anchors = insideAnchors(vue, size);
  final (k, _) = bodyFrame(size);
  String? nearestJoint(double reach) {
    String? best;
    var d = reach;
    for (final n in skeletonJoints) {
      for (final c in anchors[n]!) {
        final e = (c - p).distance;
        if (e <= d) (best, d) = (n, e);
      }
    }
    return best;
  }

  final skeleton = vue == 'squelette';
  // Sur l'os, tout contre l'articulation : l'articulation (assez petit pour laisser le milieu de l'os à l'os).
  if (skeleton) {
    final j = nearestJoint(min(24, 3.2 * k));
    if (j != null) return j;
  }
  final order = _order[vue]!;
  final exact = order
      .where((n) => pieces[n]!.any((piece) => piece.contains(p)))
      .firstOrNull;
  if (exact != null) return exact;
  if (skeleton) {
    final j = nearestJoint(24);
    if (j != null) return j;
  }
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

/// Le squelette ou les organes dans la silhouette (ADR 0101). [girl] : la silhouette a les cheveux longs d'une fille
/// (ADR 0100) ; les os et les organes dessinés sont les mêmes.
class InsidePainter extends CustomPainter {
  InsidePainter(this.vue, this.tried, this.target, {this.girl = false, this.bend = armRestBend, this.shown = const [], this.captions = ('Femme', 'Homme')});
  final String vue;
  /// Figure de quiz (type `corps`) : les parties mises en valeur, halo doré, sans rien à toucher.
  final List<String> shown;
  /// Le pli du bras (vue `bras` seulement) : 0 tendu, 1 plié au plus.
  final double bend;
  final Set<String> tried;
  final String? target;
  final bool girl;
  /// Les titres des deux planches de la vue `reproducteur`, traduits par l'appelant.
  final (String, String) captions;

  static const _grey = Color(0xFFBFC7C1), _ink = Color(0xFF1B211D);

  @override
  void paint(Canvas canvas, Size size) {
    if (vue == 'bras') return paintArm(canvas, size, bend, tried, target, shown: shown);
    if (vue == 'visage') return paintFace(canvas, size, tried, target, girl: girl, shown: shown);
    if (vue == 'reproducteur') return paintRepro(canvas, size, tried, target, shown: shown, captions: captions);
    final pieces = insidePieces(vue, size), anchors = insideAnchors(vue, size);
    final (k, o) = bodyFrame(size);
    Offset p(double x, double y) => o + Offset(x, y) * k;
    Paint stroke(Color c, [double w = 0.4]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = max(1.2, w * k);
    Color edge(Color c) => Color.lerp(c, Colors.black, 0.45)!;
    Color colorOf(String n, Color c) => tried.contains(n) ? _grey : c;
    final skeleton = vue == 'squelette';

    // La silhouette : pâle et bleutée comme une radiographie pour le squelette, couleur de peau claire pour les organes.
    final skin = skeleton ? const Color(0xFFDCE7EE) : const Color(0xFFF2DCC8);
    final skinEdge = skeleton
        ? const Color(0xFF9FB3C0)
        : const Color(0xFFC29A7A);
    if (girl) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromPoints(p(-10.4, 3), p(10.4, 29)),
          topLeft: Radius.circular(10 * k),
          topRight: Radius.circular(10 * k),
          bottomLeft: Radius.circular(4 * k),
          bottomRight: Radius.circular(4 * k),
        ),
        Paint()..color = Color.lerp(skinEdge, skin, 0.35)!,
      );
    }
    // Chaque partie à part, le contour de toutes d'abord : le tronc et les bras ne tournent pas dans le même sens, et
    // réunis en un seul tracé ils laissaient un trou aux épaules.
    final body = bodyPaths(size).values;
    for (final b in body) {
      canvas.drawPath(b, stroke(skinEdge, 0.7));
    }
    for (final b in body) {
      canvas.drawPath(b, Paint()..color = skin);
    }

    // Une partie : le contour, puis la couleur (grise si déjà essayée).
    void part(String n, Color c, [void Function(Color c)? details]) {
      final col = colorOf(n, c);
      for (final piece in pieces[n]!) {
        canvas
          ..drawPath(piece, stroke(edge(col), 0.5))
          ..drawPath(piece, Paint()..color = col);
      }
      details?.call(col);
    }

    // Le cerveau et ses plis (organes, système nerveux).
    void brain() {
      part('cerveau', const Color(0xFFF4B6C2), (c) {
        // Les plis du cerveau et la séparation des deux moitiés.
        canvas.drawLine(
          p(0, 2.6),
          p(0, 11.2),
          stroke(edge(c).withValues(alpha: 0.6), 0.3),
        );
        for (final sx in [-1.0, 1.0]) {
          for (final (x, y, w) in [
            (2.6, 4.6, 3.2),
            (4.2, 7.2, 3.0),
            (2.4, 9.4, 3.4),
          ]) {
            canvas.drawArc(
              Rect.fromCenter(
                center: p(x * sx, y),
                width: w * k,
                height: 1.6 * k,
              ),
              pi,
              pi,
              false,
              stroke(edge(c).withValues(alpha: 0.5), 0.25),
            );
          }
        }
      });
    }

    if (skeleton) {
      const boneColor = Color(0xFFF7F0DE);
      // Les côtes : la zone à toucher est la cage entière ; on dessine les côtes, des arcs qui partent de la colonne.
      for (final piece in pieces['cotes']!) {
        if (target == 'cotes') {
          canvas.drawPath(piece, Paint()..color = gold.withValues(alpha: 0.35));
        }
      }
      final ribs = colorOf('cotes', boneColor);
      for (final sx in [-1.0, 1.0]) {
        for (var i = 0; i < 7; i++) {
          final y = 26.6 + 2.5 * i, end = 9.6 - 0.25 * i;
          final a = p(1.6 * sx, y),
              c = p((7 - 0.2 * i) * sx, y - 1.8),
              b = p(end * sx, y + 3.2);
          final rib = Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
          canvas
            ..drawPath(rib, stroke(edge(ribs), 1.25))
            ..drawPath(rib, stroke(ribs, 0.85));
        }
      }
      // Les clavicules (pas à toucher).
      for (final sx in [-1.0, 1.0]) {
        final a = p(1.6 * sx, 24.2), c = p(7 * sx, 23), b = p(11.6 * sx, 25);
        final cl = Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
        canvas
          ..drawPath(cl, stroke(edge(boneColor), 1.2))
          ..drawPath(cl, stroke(boneColor, 0.8));
      }
      // La colonne : des vertèbres empilées, plus petites au cou.
      if (target == 'colonne') {
        canvas.drawPath(
          pieces['colonne']!.first,
          Paint()
            ..color = gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14,
        );
      }
      final spine = colorOf('colonne', boneColor);
      for (var y = 18.9; y < 48.4; y += 1.8) {
        final w = y < 24 ? 2.2 : 2.8;
        final v = RRect.fromRectAndRadius(
          Rect.fromCenter(center: p(0, y), width: w * k, height: 1.35 * k),
          Radius.circular(0.4 * k),
        );
        canvas
          ..drawRRect(v, stroke(edge(spine), 0.3))
          ..drawRRect(v, Paint()..color = spine);
      }
      part('bassin', boneColor, (c) {
        for (final sx in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: p(3 * sx, 54.2),
              width: 2.6 * k,
              height: 2 * k,
            ),
            Paint()..color = skin,
          );
        }
      });
      part('os-jambes', boneColor, (c) {
        for (final sx in [-1.0, 1.0]) {
          // La rotule devant le genou, et les os du pied.
          canvas.drawOval(
            Rect.fromCenter(
              center: p(5.5 * sx, 73.8),
              width: 2.6 * k,
              height: 2.2 * k,
            ),
            Paint()..color = c,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: p(5.5 * sx, 91.8),
              width: 2.8 * k,
              height: 2 * k,
            ),
            Paint()..color = c,
          );
          for (var j = 0; j < 5; j++) {
            canvas
              ..drawLine(
                p(5.5 * sx, 92.2),
                p((3 + 1.6 * j) * sx, 96.2),
                stroke(edge(c), 0.75),
              )
              ..drawLine(
                p(5.5 * sx, 92.2),
                p((3 + 1.6 * j) * sx, 96.2),
                stroke(c, 0.45),
              );
          }
        }
      });
      part('os-bras', boneColor, (c) {
        for (final sx in [-1.0, 1.0]) {
          // Les os de la main : le poignet, puis les doigts, le pouce du côté du corps.
          canvas.drawOval(
            Rect.fromCenter(
              center: p(17.6 * sx, 52.8),
              width: 2.8 * k,
              height: 2 * k,
            ),
            Paint()..color = c,
          );
          for (var j = 0; j < 5; j++) {
            final tip = j == 0
                ? p(15.2 * sx, 56)
                : p((16.4 + 0.9 * j) * sx, 58.8);
            canvas
              ..drawLine(p(17.6 * sx, 53.4), tip, stroke(edge(c), 0.7))
              ..drawLine(p(17.6 * sx, 53.4), tip, stroke(c, 0.4));
          }
        }
      });
      // La mâchoire et les dents, sous le crâne (pas à toucher).
      final jaw = RRect.fromRectAndCorners(
        Rect.fromPoints(p(-4.6, 13.4), p(4.6, 18.2)),
        bottomLeft: Radius.circular(2.6 * k),
        bottomRight: Radius.circular(2.6 * k),
      );
      canvas
        ..drawRRect(jaw, stroke(edge(boneColor), 0.5))
        ..drawRRect(jaw, Paint()..color = boneColor);
      part('crane', boneColor, (c) {
        final hole = Paint()..color = const Color(0xFF4A4F55);
        for (final sx in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: p(2.7 * sx, 9.4),
              width: 3.8 * k,
              height: 3.4 * k,
            ),
            hole,
          );
        }
        canvas.drawPath(
          Path()..addPolygon([p(-0.9, 11.6), p(0.9, 11.6), p(0, 13.4)], true),
          hole,
        );
      });
      for (var x = -2.4; x <= 2.45; x += 0.8) {
        canvas.drawLine(p(x, 15.6), p(x, 16.8), stroke(edge(boneColor), 0.2));
      }
      // Les articulations : un rond à chaque endroit où le corps plie ou tourne (la forme, pas seulement la couleur).
      for (final n in skeletonJoints) {
        for (final c in anchors[n]!) {
          if (n == target || shown.contains(n)) {
            canvas.drawCircle(c, 1.6 * k + 7, Paint()..color = gold);
          }
          final col = tried.contains(n) ? _grey : const Color(0xFF1E8C7E);
          canvas
            ..drawCircle(
              c,
              1.6 * k,
              Paint()..color = Colors.white.withValues(alpha: 0.6),
            )
            ..drawCircle(c, 1.6 * k, stroke(col, 0.45));
        }
      }
    } else if (vue == 'nerveux') {
      // Les nerfs jaunes (couleur des planches d'anatomie), la moelle dans le dos, le cerveau, les yeux qui voient.
      part('nerfs', const Color(0xFFF2C94C));
      part('moelle', const Color(0xFFE0A526));
      brain();
      part('yeux', Colors.white, (c) {
        for (final e in anchors['yeux']!) {
          canvas.drawCircle(e, 0.6 * k, Paint()..color = tried.contains('yeux') ? _grey : const Color(0xFF5A3A22));
        }
      });
    } else {
      // Les yeux, petits, sous le cerveau : on voit que c'est une tête.
      for (final sx in [-1.0, 1.0]) {
        canvas.drawCircle(p(3.2 * sx, 13), 0.7 * k, Paint()..color = _ink);
      }
      part('poumons', const Color(0xFFF19C9C), (c) {
        for (final sx in [-1.0, 1.0]) {
          for (final (dx, dy) in [(2.6, 5.0), (3.2, 9.0), (2.4, 12.0)]) {
            canvas.drawLine(
              p(4.2 * sx, 30 + dy * 0.4),
              p((4.2 + dx) * sx, 30 + dy),
              stroke(edge(c).withValues(alpha: 0.4), 0.25),
            );
          }
        }
      });
      part('foie', const Color(0xFFA0453A));
      part('gros-intestin', const Color(0xFFC98552), (c) {
        // Les plis du gros intestin.
        for (final (x, y, vertical) in [
          (-7.4, 55.0, false),
          (-7.4, 58.2, false),
          (-3.8, 52.8, true),
          (0.0, 52.8, true),
          (3.8, 52.8, true),
          (7.4, 55.0, false),
          (7.4, 58.0, false),
        ]) {
          final d = vertical ? const Offset(0, 1.1) : const Offset(1.1, 0);
          canvas.drawLine(
            p(x, y) - d * k,
            p(x, y) + d * k,
            stroke(edge(c).withValues(alpha: 0.5), 0.25),
          );
        }
      });
      part('intestin-grele', const Color(0xFFF6C99A), (c) {
        // L'intestin grêle replié sur lui-même.
        for (var row = 0; row < 3; row++) {
          final y = 55.6 + 2 * row;
          final path = Path()..moveTo(p(-4, y).dx, p(-4, y).dy);
          for (var i = 0; i < 4; i++) {
            final x0 = -4 + 2 * i;
            path.quadraticBezierTo(
              p(x0 + 1, y + (i.isEven ? -1 : 1)).dx,
              p(x0 + 1, y + (i.isEven ? -1 : 1)).dy,
              p(x0 + 2, y).dx,
              p(x0 + 2, y).dy,
            );
          }
          canvas.drawPath(path, stroke(edge(c).withValues(alpha: 0.55), 0.3));
        }
      });
      part('estomac', const Color(0xFFF0A868));
      part('oesophage', const Color(0xFFE59A6E));
      part('coeur', const Color(0xFFD32F2F), (c) {
        // L'aorte, le gros vaisseau qui part du cœur.
        final a = Path()
          ..moveTo(p(2.2, 33.4).dx, p(2.2, 33.4).dy)
          ..quadraticBezierTo(
            p(1.8, 30.4).dx,
            p(1.8, 30.4).dy,
            p(4.4, 30.8).dx,
            p(4.4, 30.8).dy,
          )
          ..lineTo(p(4.6, 33.2).dx, p(4.6, 33.2).dy);
        canvas
          ..drawPath(a, stroke(edge(c), 1.25))
          ..drawPath(a, stroke(c, 0.9));
      });
      brain();
      part('bouche', const Color(0xFFC2185B));
    }

    // La partie montrée : un anneau doré autour d'elle, posé par-dessus le dessin mais jamais sur elle (découpé à son
    // contour). Dessiné sous les parties, le halo du cœur disparaissait derrière les poumons (figure de quiz, 2026-12-06).
    // Épaisseur proportionnelle : 14 sur le grand corps de l'activité, plus fine sur la petite figure d'une question.
    for (final n in {?target, ...shown}) {
      if (skeletonJoints.contains(n)) continue;
      for (final piece in pieces[n] ?? const <Path>[]) {
        canvas
          ..save()
          ..clipPath(Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), piece))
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

    // Partie déjà essayée : une croix en plus du gris (jamais la couleur seule, docs/design.md).
    for (final n in tried) {
      final cross = Paint()
        ..color = _ink
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      for (final c in anchors[n] ?? const <Offset>[]) {
        final r = 1.2 * k;
        canvas
          ..drawLine(c + Offset(-r, -r), c + Offset(r, r), cross)
          ..drawLine(c + Offset(r, -r), c + Offset(-r, r), cross);
      }
    }
  }

  @override
  bool shouldRepaint(InsidePainter old) => true;
}
