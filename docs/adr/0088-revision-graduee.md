# 0088 — Révision graduée selon les essais

- **Date** : 2026-11-29 · **Statut** : accepté (innovation choisie par Antsa : « révision espacée intelligente »).
- **Contexte** : une notion montait d'une boîte dès qu'elle était trouvée, même au troisième essai ; un seul oubli la
  renvoyait en boîte 1 (révision chaque jour). Le reste existait déjà : « À revoir » sur l'accueil, question proche,
  défi du jour, bilan de la semaine pour les parents (ADR 0071).
- **Décision** (`core/leitner.dart`) : trouvée du premier coup → boîte suivante ; trouvée après plusieurs essais → même
  boîte ; manquée → deux boîtes en arrière (jamais sous 1) ; 6e boîte à 32 jours. Idée des systèmes à notes de rappel
  (SuperMemo, Wozniak 1990, https://www.super-memory.com/english/ol/sm2.htm), simplifiée ; l'espacement lui-même :
  Cepeda et al. 2006, https://doi.org/10.1037/0033-2909.132.3.354.
- **Supposé** : les pas (même boîte, −2, 32 jours) sont des choix de l'app, à mesurer avec des enfants.
- **Vérifié** : `test/core_test.dart` (plafond à 32 jours, même boîte après plusieurs essais, −2 après un oubli).
