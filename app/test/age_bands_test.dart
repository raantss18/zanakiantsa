import 'package:flutter_test/flutter_test.dart';
import 'package:zanakiantsa/core/day.dart';
import 'package:zanakiantsa/core/events.dart';
import 'package:zanakiantsa/ui/universe.dart';

/// Une interface par tranche d'âge (ADR 0090, demande d'Antsa du 2026-11-29).
void main() {
  test('activités par jour : 3 de 5 à 10 ans, 4 de 11 à 14, 6 à partir de 15', () {
    expect([for (final a in [5, 10, 11, 14, 15, 17]) activitiesPerDay(bandForAge(a).index)], [3, 3, 4, 4, 6, 6]);
  });

  test('temps proposé : jusqu\'à 1 h 30, puis 3 h dès 11 ans, et « Sans limite » proposé (pas imposé) dès 15 ans', () {
    expect(minuteChoices(band: Band.petits.index), [30, 45, 60, 90]);
    expect(minuteChoices(band: Band.moyens.index), [30, 45, 60, 90, 120, 180]);
    expect(minuteChoices(band: Band.grands.index), [30, 45, 60, 90, 120, 180, unlimitedMinutes]);
    expect(defaultDailyMinutes, isNot(unlimitedMinutes), reason: 'jamais sans limite d\'office');
  });

  test('une journée de 4 ou 6 domaines : tous différents, et chacun revient selon son poids', () {
    const weights = {'lire': 9, 'compter': 7, 'anglais': 6, 'nature': 6, 'explorer': 6, 'code': 3, 'echecs': 2, 'piano': 2};
    final candidates = weights.keys.toList();
    for (final count in [4, 6]) {
      final seen = <String, int>{};
      for (var d = 0; d < 200; d++) {
        final day = weightedDay(d, weights, candidates, count: count);
        expect(day.length, count);
        expect(day.toSet().length, count, reason: 'jour $d');
        for (final t in day) {
          seen[t] = (seen[t] ?? 0) + 1;
        }
      }
      // Le français (poids 9) revient plus souvent que le piano (poids 2).
      expect(seen['lire']!, greaterThan(seen['piano']!));
    }
  });

  test('sans limite : aucune activité n\'est jamais « finie », le temps joué reste compté', () {
    final now = DateTime(2026, 11, 30, 18);
    final long = SessionLog(theme: 'lire', started: DateTime(2026, 11, 30, 9), ended: DateTime(2026, 11, 30, 14), complete: true);
    final plan = DayPlan.of(now, [long], minutes: unlimitedMinutes, count: 6);
    expect(plan.finished, isFalse);
    final lire = plan.items.where((i) => i.theme == 'lire');
    if (lire.isNotEmpty) expect(lire.first.done, const Duration(hours: 5));
  });
}
