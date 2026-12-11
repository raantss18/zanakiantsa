import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_parsing/path_parsing.dart';

import '../l10n/l10n.dart';
import 'theme.dart';

/// Les dessins de l'app qui se tracent tout seuls pendant le cours (ADR 0127), dans l'esprit des vidéos dessinées à la
/// main : d'abord le contour au crayon, forme après forme, puis la couleur. Rien n'est ajouté à l'app : ce sont les
/// images de `assets/art`, lues et retracées sur l'appareil.

/// Temps de tracé par image, et pause finale : la séance attend ce temps avant de passer à l'exemple.
const sketchPerImage = Duration(milliseconds: 2800);
Duration sketchDuration(int images) => sketchPerImage * images;

/// Côté de la grille des images (viewBox « 0 0 36 36 »).
const _box = 36.0;

/// Une forme d'une image : son contour et sa couleur.
class SketchShape {
  SketchShape(this.path, this.color);
  final Path path;
  final Color color;
  late final List<ui.PathMetric> metrics = path.computeMetrics().toList();
  late final double length = metrics.fold(0.0, (s, m) => s + m.length);
}

class _Proxy extends PathProxy {
  final path = Path();
  @override
  void close() => path.close();
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

final _tag = RegExp(r'<(/?)(g|path|circle|ellipse)\b([^>]*?)(/?)>');
final _attr = RegExp(r'([a-z-]+)="([^"]*)"');

/// Lit une image de `assets/art` (chemins, cercles, ellipses, groupes colorés, rotations) : ses formes, dans l'ordre
/// du fichier. Une forme illisible est laissée de côté plutôt que de faire échouer le cours.
List<SketchShape> parseSketch(String svg) {
  final shapes = <SketchShape>[];
  final fills = <String?>[];
  for (final m in _tag.allMatches(svg)) {
    final a = {for (final x in _attr.allMatches(m[3]!)) x[1]!: x[2]!};
    if (m[2] == 'g') {
      if (m[1] == '/') {
        if (fills.isNotEmpty) fills.removeLast();
      } else if (m[4] != '/') {
        fills.add(a['fill'] ?? (fills.isEmpty ? null : fills.last));
      }
      continue;
    }
    final fill = a['fill'] ?? (fills.isEmpty ? null : fills.last) ?? '#000000';
    final hex = fill.startsWith('#') ? fill.substring(1) : '';
    final rgb = int.tryParse(hex.length == 3 ? hex.split('').map((c) => '$c$c').join() : hex, radix: 16);
    if (rgb == null) continue;
    double n(String k) => double.tryParse(a[k] ?? '') ?? 0;
    Path path;
    try {
      if (m[2] == 'path') {
        final p = _Proxy();
        writeSvgPathDataToPath(a['d'], p);
        path = p.path;
      } else if (m[2] == 'circle') {
        path = Path()..addOval(Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')));
      } else {
        path = Path()..addOval(Rect.fromCenter(center: Offset(n('cx'), n('cy')), width: 2 * n('rx'), height: 2 * n('ry')));
      }
    } catch (_) {
      continue;
    }
    final r = RegExp(r'rotate\(([^)]*)\)').firstMatch(a['transform'] ?? '');
    if (r != null) {
      final v = [for (final s in r[1]!.split(RegExp(r'[ ,]+'))) double.tryParse(s) ?? 0];
      final cx = v.length > 2 ? v[1] : 0.0, cy = v.length > 2 ? v[2] : 0.0;
      final t = Matrix4.identity()
        ..translateByDouble(cx, cy, 0, 1)
        ..rotateZ(v[0] * pi / 180)
        ..translateByDouble(-cx, -cy, 0, 1);
      path = path.transform(t.storage);
    }
    final opacity = double.tryParse(a['opacity'] ?? a['fill-opacity'] ?? '') ?? 1;
    shapes.add(SketchShape(path, Color(0xFF000000 | rgb).withValues(alpha: opacity)));
  }
  return shapes;
}

/// Part du temps passée à tracer les contours ; le reste met la couleur.
const _outlinePart = 0.6;

/// Peint une image à l'avancement [t] (0 → feuille blanche, 1 → image finie), dans [rect].
void paintSketch(Canvas canvas, Rect rect, List<SketchShape> shapes, double t) {
  if (shapes.isEmpty || t <= 0) return;
  final k = min(rect.width, rect.height) / _box;
  canvas.save();
  canvas.translate(rect.center.dx - _box * k / 2, rect.center.dy - _box * k / 2);
  canvas.scale(k);
  final pencil = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.45
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF3A3F3C);
  // Les contours, forme après forme, jusqu'à la pointe du crayon.
  final total = shapes.fold(0.0, (s, x) => s + x.length);
  var left = (t / _outlinePart).clamp(0.0, 1.0) * total;
  for (final s in shapes) {
    if (left <= 0) break;
    for (final m in s.metrics) {
      if (left <= 0) break;
      canvas.drawPath(m.extractPath(0, min(left, m.length)), pencil);
      left -= m.length;
    }
  }
  // Puis la couleur, forme après forme, par-dessus le crayon.
  if (t > _outlinePart) {
    final f = (t - _outlinePart) / (1 - _outlinePart) * shapes.length;
    for (final (i, s) in shapes.indexed) {
      final a = (f - i).clamp(0.0, 1.0);
      if (a <= 0) break;
      canvas.drawPath(s.path, Paint()..color = s.color.withValues(alpha: s.color.a * a));
    }
  }
  canvas.restore();
}

class SketchView extends StatefulWidget {
  const SketchView({super.key, required this.codes});

  /// Une à trois images de `assets/art`, tracées l'une après l'autre.
  final List<String> codes;

  @override
  State<SketchView> createState() => _SketchViewState();
}

class _SketchViewState extends State<SketchView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: sketchDuration(widget.codes.length));
  List<List<SketchShape>>? _images;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final images = <List<SketchShape>>[];
    for (final code in widget.codes) {
      try {
        images.add(parseSketch(await rootBundle.loadString('assets/art/$code.svg')));
      } catch (_) {
        images.add(const []);
      }
    }
    if (!mounted) return;
    setState(() => _images = images);
    _still ? _c.value = 1 : _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.of(context).disableAnimations;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.codes.length;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: AspectRatio(
          aspectRatio: n == 1 ? 4 / 3 : n == 2 ? 2 : 2.6,
          child: Semantics(
            button: true,
            label: t('Dessin du cours. Touche pour le revoir.'),
            child: GestureDetector(
              onTap: () => _still ? null : _c.forward(from: 0),
              child: Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: cardShadow),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => CustomPaint(size: Size.infinite, painter: _SketchPainter(_images, _c.value)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.images, this.progress);
  final List<List<SketchShape>>? images;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final images = this.images;
    if (images == null) return;
    final n = images.length, w = size.width / n;
    for (final (i, shapes) in images.indexed) {
      // Chaque image a sa part du temps, l'une après l'autre.
      final t = (progress * n - i).clamp(0.0, 1.0);
      paintSketch(canvas, Rect.fromLTWH(i * w, 0, w, size.height).deflate(min(w, size.height) * 0.12), shapes, t);
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) => old.progress != progress || old.images != images;
}
