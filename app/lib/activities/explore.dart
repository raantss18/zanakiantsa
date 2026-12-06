import 'dart:math';

import 'package:flutter/material.dart';

import '../content/content.dart';
import '../l10n/l10n.dart';
import '../ui/session.dart';
import '../ui/theme.dart';
import '../ui/three.dart';
import 'choose.dart';
import 'arm.dart';
import 'inside.dart';

/// Explorer (ADR 0024) : des scènes qu'on tourne et qu'on touche — un solide en 3D à nommer, le système solaire, le
/// corps humain. Une question écrite et dite ; toucher la bonne chose = réussi.

/// Solide : il tourne (au doigt ou tout seul), on touche son nom parmi trois.
class SolidActivity extends StatefulWidget {
  const SolidActivity({super.key, required this.attempt});
  final Attempt attempt;
  @override
  State<SolidActivity> createState() => _SolidActivityState();
}

class _SolidActivityState extends State<SolidActivity> {
  Attempt get a => widget.attempt;
  late final List<String> ids = List<String>.from(a.skill.params['solides'] as List);
  late final String right = ids[a.question.n];
  late final List<String> choices = () {
    final r = Random(a.question.a);
    return [right, ...(ids.where((i) => i != right).toList()..shuffle(r)).take(2)]..shuffle(r);
  }();
  final tried = <String>{};

  @override
  void initState() {
    super.initState();
    a.addListener(_changed);
    a.show('question').then((_) => a.say('consigne'));
  }

  @override
  void dispose() {
    a.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final u = a.app.universe;
    final shown = a.demonstrate || a.solved;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(28), boxShadow: cardShadow),
            child: Stack(children: [
              Positioned.fill(child: SolidView(mesh: solids[right]!, color: u.night ? u.primary : u.onCard, label: t('Un solide qui tourne'))),
              Positioned(right: 12, bottom: 8, child: Icon(Icons.threesixty_rounded, size: 36, color: const Color(0xFF8A948E), semanticLabel: t('Tourne-le avec ton doigt'))),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
          for (final id in choices)
            PicButton(
              size: 132,
              tried: tried.contains(id),
              highlight: shown && id == right,
              onPressed: a.busy || a.finished || tried.contains(id)
                  ? null
                  : () {
                      if (id != right) setState(() => tried.add(id));
                      a.submit(id == right);
                    },
              // « le cylindre » en 24 à 130 % dépassait le bouton : il rétrécit plutôt que d'être coupé.
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(solidNames[id]!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: ink))),
            ),
        ]),
      ]),
    );
  }
}

/// Une planète : ordre depuis le Soleil (NASA), nom, couleur et taille dessinée (ordre des tailles respecté, pas
/// l'échelle).
class Planet {
  const Planet(this.id, this.name, this.color, this.radius, {this.ring = false});
  final String id, name;
  final Color color;
  final double radius;
  final bool ring;
}

const planets = [
  Planet('mercure', 'Mercure', Color(0xFF9E9E9E), 7),
  Planet('venus', 'Vénus', Color(0xFFE6C17A), 10),
  Planet('terre', 'la Terre', Color(0xFF2E7DD7), 10.5),
  Planet('mars', 'Mars', Color(0xFFC1440E), 8),
  Planet('jupiter', 'Jupiter', Color(0xFFD9A066), 22),
  Planet('saturne', 'Saturne', Color(0xFFE3C98D), 18, ring: true),
  Planet('uranus', 'Uranus', Color(0xFF8FD3DE), 13),
  Planet('neptune', 'Neptune', Color(0xFF3F5FD9), 13),
];

/// Système solaire en 3D : orbites inclinées qu'on tourne au doigt ; on touche la planète demandée.
class PlanetsActivity extends StatefulWidget {
  const PlanetsActivity({super.key, required this.attempt});
  final Attempt attempt;
  @override
  State<PlanetsActivity> createState() => _PlanetsActivityState();
}

class _PlanetsActivityState extends State<PlanetsActivity> with SingleTickerProviderStateMixin {
  Attempt get a => widget.attempt;
  late final Item item = a.skill.items[a.question.n];
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  late final List<double> angles = () {
    final r = Random(a.question.a);
    return [for (var i = 0; i < planets.length; i++) r.nextDouble() * 2 * pi];
  }();
  double yaw = 0, pitch = 0.95;
  final tried = <String>{};
  List<(Planet, Offset, double)> _drawn = [];

  @override
  void initState() {
    super.initState();
    a.addListener(_changed);
    a.show('question').then((_) => a.say('consigne'));
  }

  @override
  void dispose() {
    a.removeListener(_changed);
    _spin.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _tap(Offset p) {
    if (a.busy || a.finished) return;
    // La planète la plus proche du doigt, dans un rayon d'au moins 26 dp (cible tactile suffisante pour les petites).
    (Planet, double)? best;
    for (final (pl, c, r) in _drawn) {
      final d = (p - c).distance;
      if (d <= max(r, 26) && (best == null || d < best.$2)) best = (pl, d);
    }
    if (best == null || tried.contains(best.$1.id)) return;
    final ok = best.$1.id == item.target;
    if (!ok) setState(() => tried.add(best!.$1.id));
    a.submit(ok, why: ok ? null : thatIs(t(best.$1.name)));
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF0B1630), borderRadius: BorderRadius.circular(28), boxShadow: cardShadow),
        clipBehavior: Clip.antiAlias,
        child: GestureDetector(
          onPanUpdate: (d) => setState(() {
            yaw += d.delta.dx * 0.01;
            pitch = (pitch + d.delta.dy * 0.01).clamp(0.2, 1.5);
          }),
          onTapUp: (d) => _tap(d.localPosition),
          child: AnimatedBuilder(
            animation: _spin,
            builder: (_, _) => CustomPaint(
              size: Size.infinite,
              painter: _SolarPainter(
                yaw: yaw + (still ? 0 : _spin.value * 2 * pi),
                pitch: pitch,
                angles: angles,
                tried: tried,
                target: (a.demonstrate || a.solved) ? item.target : null,
                onDrawn: (d) => _drawn = d,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SolarPainter extends CustomPainter {
  _SolarPainter({required this.yaw, required this.pitch, required this.angles, required this.tried, required this.target, required this.onDrawn});
  final double yaw, pitch;
  final List<double> angles;
  final Set<String> tried;
  final String? target;
  final void Function(List<(Planet, Offset, double)>) onDrawn;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final unit = min(size.width, size.height) * 0.46 / (planets.length + 1);
    Offset proj(V3 p) => Offset(c.dx + p.x, c.dy + p.y);
    // Étoiles du fond, toujours au même endroit.
    final stars = Random(7);
    final dot = Paint()..color = const Color(0x66FFFFFF);
    for (var i = 0; i < 80; i++) {
      canvas.drawCircle(Offset(stars.nextDouble() * size.width, stars.nextDouble() * size.height), stars.nextDouble() * 1.4 + 0.3, dot);
    }
    final orbit = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < planets.length; i++) {
      final r = unit * (i + 1.6);
      canvas.drawPath(
        Path()..addPolygon([for (var k = 0; k <= 64; k++) proj(V3(r * cos(2 * pi * k / 64), 0, r * sin(2 * pi * k / 64)).rotate(yaw, pitch))], false),
        orbit,
      );
    }
    final bodies = <(double, Planet?, Offset, double)>[(0, null, c, unit * 0.9)];
    for (final (i, pl) in planets.indexed) {
      final r = unit * (i + 1.6);
      final p = V3(r * cos(angles[i]), 0, r * sin(angles[i])).rotate(yaw, pitch);
      bodies.add((p.z, pl, proj(p), pl.radius * (unit / 22).clamp(0.8, 1.6)));
    }
    bodies.sort((x, y) => y.$1.compareTo(x.$1));
    final drawn = <(Planet, Offset, double)>[];
    for (final (_, pl, o, rad) in bodies) {
      final color = pl?.color ?? const Color(0xFFFFC83D);
      if (pl == null) {
        canvas.drawCircle(o, rad * 1.6, Paint()..color = const Color(0x33FFC83D));
      }
      if (pl?.ring ?? false) {
        canvas.drawOval(Rect.fromCenter(center: o, width: rad * 4, height: rad * 4 * sin(pitch).abs().clamp(0.25, 1)),
            Paint()
              ..color = const Color(0xCCE8D7A8)
              ..style = PaintingStyle.stroke
              ..strokeWidth = rad * 0.35);
      }
      canvas.drawCircle(
        o,
        rad,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-0.4, -0.4), colors: [Color.lerp(color, Colors.white, 0.35)!, color, Color.lerp(color, Colors.black, 0.45)!])
              .createShader(Rect.fromCircle(center: o, radius: rad)),
      );
      if (pl == null) continue;
      drawn.add((pl, o, rad));
      if (tried.contains(pl.id)) {
        canvas.drawCircle(o, rad + 4, Paint()
          ..color = const Color(0xFF8A948E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
      if (pl.id == target) {
        canvas.drawCircle(o, rad + 7, Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
        final tp = TextPainter(
          text: TextSpan(text: t(pl.name), style: const TextStyle(fontFamily: 'Andika', fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, o + Offset(-tp.width / 2, rad + 10));
      }
    }
    onDrawn(drawn);
  }

  @override
  bool shouldRepaint(_SolarPainter old) => true;
}

/// Les parties du corps (programme de maternelle : bras, mains, jambes, tête, cou, tronc… ; pieds ajoutés), chacune
/// touchable.
const bodyParts = {
  'tete': 'la tête', 'cou': 'le cou', 'tronc': 'le tronc', 'bras': 'les bras', 'mains': 'les mains', 'jambes': 'les jambes', 'pieds': 'les pieds',
};

/// L'échelle et l'origine du dessin : le corps tient dans 100 unités de haut (ADR 0099), centré dans [s].
(double, Offset) bodyFrame(Size s) {
  final k = min(s.width / 56, s.height / 106);
  return (k, Offset(s.width / 2, (s.height - 98 * k) / 2));
}

/// Plusieurs formes posées l'une sur l'autre en une seule partie. Toutes tournent dans le même sens et le remplissage
/// est « non nul » : là où elles se recouvrent, pas de trou (les unions de `Path.combine` laissaient des demi-lunes
/// blanches aux coudes et aux genoux sur l'émulateur, 2026-12-06).
Path togetherPath(Iterable<Path> shapes) {
  final out = Path()..fillType = PathFillType.nonZero;
  for (final sh in shapes) {
    out.addPath(sh, Offset.zero);
  }
  return out;
}

/// Un membre : des segments qui s'affinent, arrondis aux articulations ([pts] : centre et demi-largeur de chacune).
Path limbPath(List<(Offset, double)> pts) => togetherPath([
      Path()..addOval(Rect.fromCircle(center: pts.first.$1, radius: pts.first.$2)),
      for (var i = 0; i + 1 < pts.length; i++) ...[
        _quad(pts[i], pts[i + 1]),
        Path()..addOval(Rect.fromCircle(center: pts[i + 1].$1, radius: pts[i + 1].$2)),
      ],
    ]);

/// Le segment entre deux articulations, tracé dans le sens des aiguilles d'une montre comme les ovales.
Path _quad((Offset, double) from, (Offset, double) to) {
  final (a, ra) = from;
  final (b, rb) = to;
  final d = b - a, n = Offset(-d.dy, d.dx) / d.distance;
  var q = [a + n * ra, b + n * rb, b - n * rb, a - n * ra];
  var area = 0.0;
  for (var i = 0; i < 4; i++) {
    area += q[i].dx * q[(i + 1) % 4].dy - q[(i + 1) % 4].dx * q[i].dy;
  }
  if (area < 0) q = q.reversed.toList();
  return Path()..addPolygon(q, true);
}

/// Les parties du corps d'un enfant vu de face (ADR 0099), dessinées par l'app : épaules, coudes, mains avec leurs
/// doigts, genoux, pieds chaussés. Proportions : environ six têtes de haut. Chaque partie est une zone à toucher.
Map<String, Path> bodyPaths(Size s) {
  final (k, o) = bodyFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  Path oval(double x, double y, double rx, double ry) =>
      Path()..addOval(Rect.fromCenter(center: p(x, y), width: 2 * rx * k, height: 2 * ry * k));
  Path both(Path Function(double sx) f) => togetherPath([f(-1), f(1)]);
  Path hand(double sx) => togetherPath([
        oval(17.9 * sx, 55.2, 2.7, 3.3),
        for (final (dx, y, ry) in [(-1.85, 58.5, 1.5), (-0.62, 58.9, 1.75), (0.62, 58.9, 1.75), (1.85, 58.4, 1.45)])
          oval((17.9 + dx) * sx, y, 0.66, ry),
        // Le pouce, du côté du corps.
        oval(15.2 * sx, 54.9, 0.95, 2.1),
      ]);

  final torso = Path()
    ..moveTo(p(-3.2, 22.6).dx, p(-3.2, 22.6).dy)
    ..quadraticBezierTo(p(-9, 22.3).dx, p(-9, 22.3).dy, p(-13.4, 25.8).dx, p(-13.4, 25.8).dy)
    ..lineTo(p(-10.8, 32).dx, p(-10.8, 32).dy)
    ..quadraticBezierTo(p(-9.2, 42).dx, p(-9.2, 42).dy, p(-10.4, 55.5).dx, p(-10.4, 55.5).dy)
    ..quadraticBezierTo(p(0, 57.2).dx, p(0, 57.2).dy, p(10.4, 55.5).dx, p(10.4, 55.5).dy)
    ..quadraticBezierTo(p(9.2, 42).dx, p(9.2, 42).dy, p(10.8, 32).dx, p(10.8, 32).dy)
    ..lineTo(p(13.4, 25.8).dx, p(13.4, 25.8).dy)
    ..quadraticBezierTo(p(9, 22.3).dx, p(9, 22.3).dy, p(3.2, 22.6).dx, p(3.2, 22.6).dy)
    ..quadraticBezierTo(p(0, 26).dx, p(0, 26).dy, p(-3.2, 22.6).dx, p(-3.2, 22.6).dy)
    ..close();
  final shoes = both((sx) => Path()
    ..addRRect(RRect.fromRectAndCorners(
      Rect.fromPoints(p(2.8 * sx, 91.2), p(11.4 * sx, 97.4)),
      topLeft: Radius.circular((sx < 0 ? 3.4 : 1.8) * k),
      bottomLeft: Radius.circular((sx < 0 ? 2.6 : 1.4) * k),
      topRight: Radius.circular((sx < 0 ? 1.8 : 3.4) * k),
      bottomRight: Radius.circular((sx < 0 ? 1.4 : 2.6) * k),
    )));
  return {
    'tete': togetherPath([oval(0, 10.2, 8, 9.3), both((sx) => oval(8.1 * sx, 11.6, 1.4, 2.1))]),
    'cou': Path()..addPolygon([p(-2.7, 18.6), p(2.7, 18.6), p(3.5, 24.4), p(-3.5, 24.4)], true),
    'tronc': torso,
    'bras': both((sx) => limbPath([(p(12.2 * sx, 27), 3.3 * k), (p(15.2 * sx, 39.5), 2.7 * k), (p(17.2 * sx, 51), 2.1 * k)])),
    'mains': both(hand),
    'jambes': togetherPath([
      both((sx) => limbPath([(p(5.2 * sx, 57.5), 4.7 * k), (p(5.4 * sx, 74), 3.5 * k), (p(5.5 * sx, 90), 2.6 * k)])),
      Path()..addRect(Rect.fromPoints(p(-5, 54), p(5, 61))),
    ]),
    'pieds': shoes,
  };
}

/// Un point sûr au milieu de chaque partie (une par côté pour les bras, les mains, les jambes et les pieds) : où
/// poser la croix d'une partie déjà essayée, et où toucher dans les tests.
Map<String, List<Offset>> bodyAnchors(Size s) {
  final (k, o) = bodyFrame(s);
  Offset p(double x, double y) => o + Offset(x, y) * k;
  return {
    'tete': [p(0, 10.2)],
    'cou': [p(0, 21)],
    'tronc': [p(0, 40)],
    'bras': [p(-14.4, 36), p(14.4, 36)],
    'mains': [p(-17.9, 55.2), p(17.9, 55.2)],
    'jambes': [p(-5.4, 76), p(5.4, 76)],
    'pieds': [p(-7, 94.4), p(7, 94.4)],
  };
}

/// La partie du corps touchée en [p], null à côté. Les petites parties d'abord (elles sont posées au bord des grandes), avec
/// une zone de toucher élargie vers 48 dp : le cou et les mains faisaient 30 à 45 dp, et un doigt à côté touchait la tête ou
/// le tronc, compté comme une erreur (revue du 2026-11-14).
String? bodyHit(Size size, Offset p) {
  final paths = bodyPaths(size);
  final (k, _) = bodyFrame(size);
  // Le tronc avant les jambes : le haut des jambes passe sous le bas du maillot.
  const order = ['mains', 'cou', 'pieds', 'tete', 'bras', 'tronc', 'jambes'];
  // D'abord ce qui est touché exactement ; la zone élargie d'une petite partie ne prend jamais le toucher d'une autre partie.
  final exact = order.where((n) => paths[n]!.contains(p)).firstOrNull;
  if (exact != null) return exact;
  // Chaque main, chaque pied a sa propre zone (les deux ensemble couvriraient tout le bas du corps).
  final anchors = bodyAnchors(size);
  for (final (n, half) in const [('cou', (3.5, 2.9)), ('mains', (3.3, 4.6)), ('pieds', (4.4, 3.2))]) {
    for (final c in anchors[n]!) {
      final b = Rect.fromCenter(center: c, width: 2 * half.$1 * k, height: 2 * half.$2 * k);
      final grow = max(0.0, (48 - min(b.width, b.height)) / 2).clamp(0.0, 3.6 * k);
      if (b.inflate(grow).contains(p)) return n;
    }
  }
  return null;
}

class BodyActivity extends StatefulWidget {
  const BodyActivity({super.key, required this.attempt});
  final Attempt attempt;
  @override
  State<BodyActivity> createState() => _BodyActivityState();
}

class _BodyActivityState extends State<BodyActivity> {
  Attempt get a => widget.attempt;
  late final Item item = a.skill.items[a.question.n];
  /// Sous la peau (ADR 0101) : `squelette` ou `organes` ; sans vue, le corps habillé (ADR 0099).
  late final String? vue = a.skill.params['vue'] as String?;
  /// Le pli du bras (vue `bras`, ADR 0102), qu'on change en glissant le doigt.
  double bend = armRestBend;
  final tried = <String>{};
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    a.addListener(_changed);
    a.show('question').then((_) => a.say('consigne'));
  }

  @override
  void dispose() {
    a.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  void _tap(Offset p) {
    if (a.busy || a.finished) return;
    // Les petites parties (mains, cou) d'abord : elles sont posées au bord des grandes.
    final v = vue;
    final hit = v == null ? bodyHit(_size, p) : insideHit(v, _size, p, bend: bend);
    if (hit == null || tried.contains(hit)) return;
    final ok = hit == item.target;
    if (!ok) setState(() => tried.add(hit));
    a.submit(ok, why: ok ? null : thatIs(t((v == null ? bodyParts : insideViews[v]!)[hit]!)));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(28), boxShadow: cardShadow),
          child: LayoutBuilder(builder: (_, k) {
            _size = Size(k.maxWidth, k.maxHeight);
            return GestureDetector(
              onTapUp: (d) => _tap(d.localPosition),
              onPanUpdate: vue == 'bras' ? (d) => setState(() => bend = armBendAt(_size, d.localPosition)) : null,
              child: CustomPaint(
                size: Size.infinite,
                painter: vue == null
                    ? BodyPainter(tried, (a.demonstrate || a.solved) ? item.target : null, girl: a.app.boy == false)
                    : InsidePainter(vue!, tried, (a.demonstrate || a.solved) ? item.target : null, girl: a.app.boy == false, bend: bend, captions: (t('Femme'), t('Homme'))),
              ),
            );
          }),
        ),
      );
}

/// Le corps à toucher (ADR 0099). [girl] : une fille quand l'enfant est une fille, un garçon sinon (demande d'Antsa,
/// ADR 0100) ; les zones à toucher sont les mêmes, seuls les cheveux et la couleur du maillot changent.
class BodyPainter extends CustomPainter {
  BodyPainter(this.tried, this.target, {this.girl = false});
  final Set<String> tried;
  final String? target;
  final bool girl;

  static const _skin = Color(0xFFD9A273), _hair = Color(0xFF2E1F17);
  static const _hairGone = Color(0xFF7B837E);
  static const _shorts = Color(0xFF2F4A6B), _shoe = Color(0xFFE4572E), _grey = Color(0xFFBFC7C1);

  @override
  void paint(Canvas canvas, Size size) {
    final paths = bodyPaths(size), anchors = bodyAnchors(size);
    final (k, o) = bodyFrame(size);
    Offset p(double x, double y) => o + Offset(x, y) * k;
    Rect band(double y0, double y1) => Rect.fromPoints(p(-30, y0), p(30, y1));
    Paint stroke(Color c, [double w = 0.4]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = max(1.4, w * k);
    Color edge(Color c) => Color.lerp(c, Colors.black, 0.45)!;
    final shirt = girl ? const Color(0xFF8E44AD) : const Color(0xFF3D8BD4);
    final headGone = tried.contains('tete');
    // Une partie : sa couleur (grise si déjà essayée), un léger dégradé de haut en bas, puis ses habits.
    void part(String n, Color base, [void Function()? clothes]) {
      final path = paths[n]!, gone = tried.contains(n), c = gone ? _grey : base;
      // Le contour d'abord, deux fois plus épais, puis la couleur par-dessus : les traits intérieurs d'une partie faite
      // de plusieurs formes (bras, main) disparaissent, il ne reste que le tour.
      // La partie montrée : un halo doré épais derrière elle (en plus de la voix qui la nomme).
      if (n == target) {
        canvas.drawPath(path, Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 14);
      }
      canvas
        ..drawPath(path, stroke(edge(c), 0.8))
        ..drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(c, Colors.white, 0.12)!, c, Color.lerp(c, Colors.black, 0.08)!],
            ).createShader(path.getBounds()),
        );
      if (!gone && clothes != null) {
        canvas
          ..save()
          ..clipPath(path);
        clothes();
        canvas.restore();
      }
    }

    // Une ombre douce sous les pieds : le personnage est posé, pas flottant.
    canvas.drawOval(Rect.fromCenter(center: p(0, 97.6), width: 30 * k, height: 3 * k), Paint()..color = const Color(0x22000000));
    part('jambes', _skin, () {
      canvas
        ..drawRect(band(50, 67.5), Paint()..color = _shorts)
        ..drawRect(band(85.5, 100), Paint()..color = Colors.white)
        ..drawLine(p(-30, 67.5), p(30, 67.5), stroke(edge(_shorts), 0.3));
    });
    if (!tried.contains('jambes')) {
      // Les genoux : un petit pli, pour que la jambe se lise comme une jambe qui plie.
      for (final sx in [-1.0, 1.0]) {
        canvas.drawArc(Rect.fromCenter(center: p(5.4 * sx, 73.6), width: 4.2 * k, height: 2.4 * k), 0.3, pi - 0.6, false, stroke(edge(_skin), 0.3));
      }
    }
    part('pieds', _shoe, () {
      canvas.drawRect(band(96, 100), Paint()..color = Colors.white);
      for (final sx in [-1.0, 1.0]) {
        for (final y in [92.6, 93.9]) {
          canvas.drawLine(p(5.2 * sx, y), p(7.6 * sx, y), stroke(Colors.white, 0.35));
        }
      }
    });
    if (girl) {
      // Les cheveux longs, derrière le cou et jusqu'aux épaules : le cou reste visible au milieu, à toucher.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromPoints(p(-10.4, 3), p(10.4, 29)),
          topLeft: Radius.circular(10 * k),
          topRight: Radius.circular(10 * k),
          bottomLeft: Radius.circular(4 * k),
          bottomRight: Radius.circular(4 * k),
        ),
        Paint()..color = headGone ? _hairGone : _hair,
      );
    }
    part('cou', Color.lerp(_skin, Colors.black, 0.06)!);
    part('tronc', shirt);
    if (!tried.contains('tronc')) {
      // Le col du maillot.
      canvas.drawPath(
        Path()
          ..moveTo(p(-3.6, 22.8).dx, p(-3.6, 22.8).dy)
          ..quadraticBezierTo(p(0, 27).dx, p(0, 27).dy, p(3.6, 22.8).dx, p(3.6, 22.8).dy),
        stroke(Color.lerp(shirt, Colors.white, 0.55)!, 0.7),
      );
    }
    part('bras', _skin, () {
      canvas
        ..drawRect(band(20, 34.5), Paint()..color = shirt)
        ..drawLine(p(-30, 34.5), p(30, 34.5), stroke(edge(shirt), 0.3));
    });
    part('mains', _skin);
    part('tete', _skin);
    // Les cheveux : une calotte courte avec une frange, au-dessus du visage.
    final hair = Path.combine(
      PathOperation.intersect,
      Path()..addOval(Rect.fromCenter(center: p(0, 9.8), width: 17.6 * k, height: 20.2 * k)),
      Path()
        ..moveTo(p(-12, -3).dx, p(-12, -3).dy)
        ..lineTo(p(12, -3).dx, p(12, -3).dy)
        ..lineTo(p(9.4, 11.4).dx, p(9.4, 11.4).dy)
        ..quadraticBezierTo(p(7.6, 4.6).dx, p(7.6, 4.6).dy, p(1.5, 5.4).dx, p(1.5, 5.4).dy)
        ..quadraticBezierTo(p(-5.6, 3.6).dx, p(-5.6, 3.6).dy, p(-9.4, 11.4).dx, p(-9.4, 11.4).dy)
        ..close(),
    );
    canvas.drawPath(hair, Paint()..color = headGone ? _hairGone : _hair);
    if (!headGone) {
      // Le visage : sourcils, yeux avec un reflet, nez, sourire et joues.
      final ink = Paint()..color = const Color(0xFF1B211D);
      for (final sx in [-1.0, 1.0]) {
        canvas
          ..drawCircle(p(5.2 * sx, 14.3), 1.5 * k, Paint()..color = const Color(0x40E0607A))
          ..drawArc(Rect.fromCenter(center: p(3.2 * sx, 9.6), width: 3 * k, height: 1.6 * k), pi + 0.4, pi - 0.8, false, stroke(_hair, 0.4))
          ..drawOval(Rect.fromCenter(center: p(3.2 * sx, 11.6), width: 1.9 * k, height: 2.3 * k), ink)
          ..drawCircle(p(3.2 * sx + 0.3, 11.1), 0.38 * k, Paint()..color = Colors.white);
      }
      canvas
        ..drawArc(Rect.fromCenter(center: p(0, 13.5), width: 1.8 * k, height: 1.4 * k), 0.3, pi - 0.6, false, stroke(edge(_skin), 0.3))
        ..drawArc(Rect.fromCenter(center: p(0, 15), width: 5 * k, height: 3.2 * k), 0.25, pi - 0.5, false, stroke(const Color(0xFF8C2F39), 0.55));
    }
    // Partie déjà essayée : une croix en plus du gris (jamais la couleur seule, docs/design.md), sur chaque côté.
    for (final n in tried) {
      final cross = Paint()
        ..color = const Color(0xFF1B211D)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      for (final c in anchors[n] ?? const <Offset>[]) {
        final r = 1.5 * k;
        canvas
          ..drawLine(c + Offset(-r, -r), c + Offset(r, r), cross)
          ..drawLine(c + Offset(r, -r), c + Offset(-r, r), cross);
      }
    }
  }

  @override
  bool shouldRepaint(BodyPainter old) => true;
}
