import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/core/piano.dart';
import 'package:zanakiantsa/core/songbook.dart';

/// « Mes partitions » (ADR 0085).
void main() {
  test(
    'chaque air tombe juste : mesures de 4 temps, un accord par demi-mesure',
    () {
      for (final s in songbook) {
        final total = s.melody.fold<double>(0, (t, n) => t + n.$2);
        expect(total % 4, 0, reason: '${s.id} : $total temps');
        expect(s.harmony.length, total ~/ 2, reason: s.id);
        // Aucune note ne déborde d'une mesure à l'autre (lecture plus simple pour un débutant).
        var t = 0.0;
        for (final (n, b) in s.melody) {
          expect((t % 4) + b, lessThanOrEqualTo(4), reason: '${s.id} $n à $t');
          t += b;
        }
      }
    },
  );

  test('la mélodie reste à la main droite (sol3 à la4) et chaque note de la mélodie va avec son accord', () {
    for (final s in songbook) {
      var t = 0.0;
      for (final (n, b) in s.melody) {
        final m = parseNote(n);
        expect(
          m,
          inInclusiveRange(parseNote('sol3'), parseNote('la4')),
          reason: '${s.id} $n',
        );
        // Sur le premier temps d'une demi-mesure, la note fait partie de l'accord (consonance), sauf notes de passage
        // d'un temps ou moins sur un temps faible.
        if (t % 2 == 0) {
          final c = chords[s.harmony[(t / 2).floor()]]!;
          final pcs = {for (final x in c.notes) x % 12};
          expect(
            pcs,
            contains(m % 12),
            reason: '${s.id} : $n sur ${c.fr} (temps $t)',
          );
        }
        t += b;
      }
    }
  });

  test('trois niveaux : la mélodie seule, puis une basse, puis l\'accord, quand l\'harmonie change', () {
    final s = songbook.first;
    final l0 = songSteps(s, 0), l1 = songSteps(s, 1), l2 = songSteps(s, 2);
    expect(l0.every((x) => x.left.isEmpty), isTrue);
    expect(l1.first.left, [parseNote('do3')]);
    expect(l2.first.left, [
      parseNote('do3'),
      parseNote('mi3'),
      parseNote('sol3'),
    ]);
    expect(
      l1.where((x) => x.left.isNotEmpty).length,
      l1.where((x) => x.chord != null).length,
    );
    // La main gauche reste sous la main droite.
    for (final st in l2) {
      for (final g in st.left) {
        expect(
          g,
          lessThan(st.melody),
          reason: '${noteName(g)} sous ${noteName(st.melody)}',
        );
      }
    }
  });

  test('étoiles et niveaux qui s\'ouvrent', () {
    expect(songStars(0), 3);
    expect(songStars(2), 2);
    expect(songStars(9), 1);
    expect(songStars(0, rhythmKept: false), 2);
    final m = decodeSongStars(encodeSongStars({'a:0': 3, 'a:1': 1}));
    expect(m, {'a:0': 3, 'a:1': 1});
    expect(songLevelOpen(m, 'a', 1), isTrue);
    expect(songLevelOpen(m, 'a', 2), isFalse);
    expect(songLevelOpen(const {}, 'b', 0), isTrue);
  });
}
