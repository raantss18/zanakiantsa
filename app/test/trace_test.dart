import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/core/trace.dart';
import 'package:zanakiantsa/ui/trace_view.dart';

Map<String, dynamic> _json() => {
      'v': 1,
      'ratio': 0.75,
      'auteur': 'B-Fianarana',
      'traits': [
        {'c': '222222', 'l': 6, 'p': [0, 0, 100, 0]},
        {'c': 'C1121F', 'l': 8, 'p': [100, 0, 100, 100, 200, 100]},
      ],
    };

void main() {
  group('tracé rejoué (ADR 0126)', () {
    test('se lit et garde l\'auteur', () {
      final t = Trace.fromJson(_json());
      expect(t.strokes.length, 2);
      expect(t.author, 'B-Fianarana');
      expect(t.strokes[0].length, 100);
      expect(t.strokes[1].length, 200);
      expect(t.strokes[1].color, 0xC1121F);
    });

    test('rien au début, tout à la fin, la pointe du crayon entre les deux', () {
      final t = Trace.fromJson(_json());
      expect(t.drawn(0), isEmpty);
      final end = t.drawn(1);
      expect(end.length, 2);
      expect(end[1].$2.last, const Point(200.0, 100.0));
      // La moitié du premier trait : 50 unités sur la longueur totale.
      final half = t.drawn(50 / t.total);
      expect(half.length, 1);
      expect(half[0].$2.last.x, closeTo(50, 0.001));
      // Premier trait fini, levée de crayon, puis 150 unités du second : au milieu de son dernier segment.
      final mid = t.drawn((100 + 60 + 150) / t.total);
      expect(mid[1].$2.last.x, closeTo(150, 0.001));
      expect(mid[1].$2.last.y, closeTo(100, 0.001));
    });

    test('dure entre 3 et 20 secondes', () {
      expect(Trace.fromJson(_json()).duration, const Duration(seconds: 3));
      final long = Trace([
        for (var i = 0; i < 200; i++) TraceStroke(0, 4, [const Point(0, 0), const Point(1000, 0)]),
      ]);
      expect(long.duration, const Duration(seconds: 20));
    });

    test('refuse un fichier qui n\'est pas un tracé', () {
      Map<String, dynamic> bad(void Function(Map<String, dynamic>) f) => _json()..also(f);
      expect(() => Trace.fromJson(bad((j) => j['v'] = 2)), throwsFormatException);
      expect(() => Trace.fromJson(bad((j) => j['traits'] = [])), throwsFormatException);
      expect(() => Trace.fromJson(bad((j) => (j['traits'] as List)[0]['p'] = [0, 0, 1200, 0])), throwsFormatException);
      expect(() => Trace.fromJson(bad((j) => (j['traits'] as List)[0]['p'] = [0, 800])), throwsFormatException);
      expect(() => Trace.fromJson(bad((j) => (j['traits'] as List)[0]['c'] = 'rouge')), throwsFormatException);
      expect(() => Trace.fromJson(bad((j) => (j['traits'] as List)[0]['l'] = 0)), throwsFormatException);
    });

    test('chaque tracé du contenu est valable et léger', () {
      final files = Directory('../content').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.trace.json'));
      for (final f in files) {
        final text = f.readAsStringSync();
        expect(text.length, lessThanOrEqualTo(traceMaxBytes), reason: f.path);
        Trace.fromJson(jsonDecode(text) as Map<String, dynamic>);
        expect(File(f.path.replaceAll('.trace.json', '.yaml')).existsSync(), isTrue, reason: '${f.path} : leçon absente');
      }
    });

    testWidgets('animations réduites : dessin fini, auteur écrit', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: TraceView(trace: Trace.fromJson(_json()))),
        ),
      ));
      await tester.pump();
      expect(find.text('Dessin : B-Fianarana'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('se trace, puis se rejoue quand on touche la feuille', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: TraceView(trace: Trace.fromJson(_json())))));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tap(find.byType(CustomPaint).last);
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    });
  });
}

extension<T> on T {
  void also(void Function(T) f) => f(this);
}
