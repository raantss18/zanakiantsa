# 0101 — Le squelette et les organes, sur la même silhouette

- **Contexte** : Antsa veut un corps plus réaliste (2026-12-06) ; l'ADR 0099 prévoyait squelette et organes sur la
  silhouette. Programme 2026 lu (annexes 1 et 2 du BO n° 24 du 11 juin 2026) : CP, « nommer les principales
  articulations et quelques os associés du squelette » (rotation : épaule, poignet, cheville… ; flexion : coude,
  genou) ; CM1, « localiser le cerveau » ; CM2, « nommer et localiser les différents organes du système digestif ».
- **Décision** : l'activité `corps` prend une `vue` facultative, `squelette` ou `organes` (`lib/activities/inside.dart`),
  dessinée par l'app (pas de planche téléchargée, ADR 0099). Deux leçons : `squelette-articulations` (CP, 12 parties)
  et `organes-corps` (CM2, 9 organes). Les articulations sont des anneaux (la forme, pas la couleur seule) qui se
  touchent dans un rond de 48 dp ; tout contre elles, elles passent avant l'os. Silhouette fille ou garçon (ADR 0100).
- **Supposé** : un schéma simplifié aide plus qu'une planche détaillée (doi 10.1007/s10648-020-09522-4) : ni trachée,
  ni sternum, la colonne vue à travers les côtes ; pas de main ni de pied comme os à toucher.
- **Reste à tester** : tablettes réelles, paysage, enfants de CP et de CM2.
