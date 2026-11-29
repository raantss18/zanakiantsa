/// Révisions en boîtes de Leitner (ADR 0007). Une carte = une compétence maîtrisée.
library;

import 'events.dart';

/// Intervalles en jours des boîtes 1 à 6 (⚠ à recaler après mesure, ADR 0007 ; 6e boîte, 32 jours : ADR 0088).
const leitnerDays = [1, 2, 4, 8, 16, 32];

class ReviewCard {
  const ReviewCard(this.box, this.due);
  final int box;
  final DateTime due;
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Révision graduée (ADR 0088, idée des systèmes à notes de rappel comme SuperMemo, simplifiée) :
/// - réussie du premier coup : boîte suivante (max 6) ;
/// - réussie après plusieurs essais : même boîte (la notion n'est pas encore solide) ;
/// - manquée : deux boîtes en arrière (au lieu de tout recommencer pour un oubli d'un jour), jamais sous la boîte 1.
/// L'échéance part du jour de la réponse.
ReviewCard review(ReviewCard? card, bool success, DateTime when, {int attempts = 1}) {
  final current = card?.box ?? 0;
  final box = (success ? (attempts <= 1 || current == 0 ? current + 1 : current) : current - 2).clamp(1, leitnerDays.length);
  // Par le calendrier, pas par tranches de 24 h : au changement d'heure, l'échéance glissait d'un jour (revue du 2026-11-14).
  final d = _day(when);
  return ReviewCard(box, DateTime(d.year, d.month, d.day + leitnerDays[box - 1]));
}

/// Rejoue le journal d'une compétence à partir du moment où elle est maîtrisée.
ReviewCard? cardFrom(List<Answer> answersOfSkill, bool Function(List<Answer>) masteredAfter) {
  ReviewCard? card;
  for (var i = 0; i < answersOfSkill.length; i++) {
    final upTo = answersOfSkill.sublist(0, i + 1);
    if (card == null) {
      if (masteredAfter(upTo)) card = review(null, true, answersOfSkill[i].at);
    } else {
      card = review(card, answersOfSkill[i].success, answersOfSkill[i].at, attempts: answersOfSkill[i].attempts);
    }
  }
  return card;
}

bool isDue(ReviewCard card, DateTime now) => !_day(now).isBefore(card.due);
