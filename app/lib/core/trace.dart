/// Tracé rejoué (ADR 0126) : un dessin fait à la main, gardé comme une suite de traits et redessiné par l'app, trait
/// après trait, comme dans les vidéos de B-Fianarana. Quelques Ko par leçon, aucune vidéo, 100 % hors ligne.
library;

import 'dart:math';

/// Largeur de la feuille, dans l'unité du fichier ; la hauteur vaut [Trace.ratio] × [traceWidth].
const traceWidth = 1000.0;

/// Poids maximal d'un tracé dans le contenu (octets du JSON) : l'app doit rester légère.
const traceMaxBytes = 60000;

/// Vitesse du crayon (unités par seconde) et longueur comptée pour chaque levée de crayon.
const _penSpeed = 900.0, _lift = 60.0;

class TraceStroke {
  TraceStroke(this.color, this.width, this.points) : length = _length(points);

  /// Couleur 0xRRGGBB.
  final int color;
  final double width;
  final List<Point<double>> points;
  final double length;

  static double _length(List<Point<double>> p) {
    var l = 0.0;
    for (var i = 1; i < p.length; i++) {
      l += p[i].distanceTo(p[i - 1]);
    }
    return l;
  }

  /// Le début du trait, sur la longueur [l].
  List<Point<double>> head(double l) {
    if (l >= length) return points;
    final out = [points.first];
    var left = l;
    for (var i = 1; i < points.length && left > 0; i++) {
      final d = points[i].distanceTo(points[i - 1]);
      if (d <= left) {
        out.add(points[i]);
        left -= d;
      } else {
        final f = left / d;
        out.add(Point(points[i - 1].x + (points[i].x - points[i - 1].x) * f, points[i - 1].y + (points[i].y - points[i - 1].y) * f));
        left = 0;
      }
    }
    return out;
  }
}

class Trace {
  Trace(this.strokes, {this.ratio = 0.75, this.author});

  /// Lit le format du contenu : `{"v":1,"ratio":0.75,"auteur":"…","traits":[{"c":"222222","l":6,"p":[x,y,x,y…]}]}`.
  /// Lève [FormatException] si le fichier n'est pas un tracé valable.
  factory Trace.fromJson(Map<String, dynamic> j) {
    if (j['v'] != 1) throw const FormatException('tracé : version inconnue');
    final ratio = (j['ratio'] as num?)?.toDouble() ?? 0.75;
    if (ratio < 0.3 || ratio > 2) throw const FormatException('tracé : ratio entre 0.3 et 2');
    final traits = j['traits'];
    if (traits is! List || traits.isEmpty) throw const FormatException('tracé : aucun trait');
    final strokes = <TraceStroke>[];
    for (final t in traits) {
      if (t is! Map) throw const FormatException('tracé : trait mal formé');
      final c = int.tryParse('${t['c']}', radix: 16);
      final l = t['l'], p = t['p'];
      if (c == null || c < 0 || c > 0xFFFFFF) throw const FormatException('tracé : couleur RRGGBB attendue');
      if (l is! num || l < 1 || l > 80) throw const FormatException('tracé : largeur entre 1 et 80');
      if (p is! List || p.length < 2 || p.length.isOdd) throw const FormatException('tracé : points x, y attendus');
      final pts = <Point<double>>[];
      for (var i = 0; i < p.length; i += 2) {
        final x = p[i], y = p[i + 1];
        if (x is! num || y is! num || x < 0 || x > traceWidth || y < 0 || y > traceWidth * ratio) {
          throw const FormatException('tracé : point hors de la feuille');
        }
        pts.add(Point(x.toDouble(), y.toDouble()));
      }
      strokes.add(TraceStroke(c, l.toDouble(), pts));
    }
    return Trace(strokes, ratio: ratio, author: j['auteur'] as String?);
  }

  final List<TraceStroke> strokes;

  /// Hauteur ÷ largeur de la feuille.
  final double ratio;

  /// Qui a dessiné, écrit sous le dessin.
  final String? author;

  /// Longueur totale à parcourir, levées de crayon comprises.
  late final double total = strokes.fold(0.0, (s, t) => s + t.length + _lift);

  /// Durée du tracé : la vitesse d'un crayon, jamais moins de 3 s ni plus de 20 s pour ne pas lasser.
  late final Duration duration = Duration(milliseconds: (total / _penSpeed * 1000).round().clamp(3000, 20000));

  /// Ce qui est déjà tracé à l'avancement [progress] (0 → rien, 1 → tout) : les traits finis en entier, le trait en
  /// cours jusqu'à la pointe du crayon.
  List<(TraceStroke, List<Point<double>>)> drawn(double progress) {
    var left = progress.clamp(0.0, 1.0) * total;
    final out = <(TraceStroke, List<Point<double>>)>[];
    for (final s in strokes) {
      if (left <= 0) break;
      out.add((s, s.head(left)));
      left -= s.length + _lift;
    }
    return out;
  }
}
