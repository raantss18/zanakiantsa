# 0110 — Piano : lire vite, contre la montre

- **Date** : 2026-12-09 · **Statut** : accepté (suite de l'ADR 0109, demande d'Antsa : continuer le piano).
- **Paramètre `chrono: true`** du mode `lecture` : le chrono part à la première note jouée (pas pendant la consigne)
  et s'arrête à la dernière. Sous la partition : « 8 notes en 6,5 s · Ton record : 5,7 s », une icône et des mots.
- **Sans punition** (règle 11) : aucun temps limite ni temps « raté » ; l'enfant ne se compare qu'à son record, gardé
  par enfant (`records_piano`). Un temps avec aide (trois erreurs ou démonstration) n'entre pas au record.
- **Leçon** `lire-vite` (CE1, après « Lire des notes à la suite ») : huit notes déjà lues, do4–ré5 en clé de sol,
  do3–sol3 sur deux portées. La consigne dit « tranquillement » : lire juste d'abord, la vitesse ensuite.
- **Supposé** : battre son propre temps motive sans stresser (aucune source citée) ; à observer avec les enfants.
- **Vérifié** : sur l'émulateur, record enregistré (5,7 s), puis « 8 notes en 6,5 s · Ton record : 5,7 s ».
- **Reste à tester** : « Nouveau record ! » à l'écran ; SM-X135G, Pad 7 ; au micro ; relecture par un professeur.
