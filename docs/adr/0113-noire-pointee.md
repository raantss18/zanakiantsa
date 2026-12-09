# 0113 — Piano : la noire pointée et la croche

- **Date** : 2026-12-09 · **Statut** : accepté (suite de l'ADR 0111, demande d'Antsa : continuer le piano).
- **Écriture** : « 1.5 » dans une cible de rythme, d'ordinaire suivi d'une croche « 0.5 » (« taaa-ti »).
- **Source** : https://fr.wikipedia.org/wiki/Point_de_prolongation (« le point augmente celle-ci de la moitié de sa
  durée ») ; la noire valant un temps, la noire pointée vaut un temps et demi (déduit, la page ne donne pas l'exemple).
- **Partition** : tête pleine, hampe, point à droite comme la blanche pointée ; nom « noire pointée » dessous ; la
  figure seule (`NoteFigurePainter`) a aussi son point. Contrôle du contenu : « 1.5 » accepté, mesures toujours justes.
- **Leçon** `rythme-noire-pointee` (CE1, après les croches et les mesures) : six rythmes, sans chiffrage puis 2/4, 3/4, 4/4.
- **Vérifié** : 527 tests ; émulateur, le point dessiné, le rythme frappé juste donne l'étoile, frappé en notes égales
  ou avec une longue pause il est refusé et l'indice « un, deux-et » s'affiche.
- **Reste à tester** : SM-X135G, Pad 7 ; frappé par un enfant (±35 %) ; le point petit dans le halo de la note jouée ;
  relecture professeur.
