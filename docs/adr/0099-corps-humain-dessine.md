# 0099 — Corps humain : une silhouette d'enfant crédible, dessinée par l'app

- **Date** : 2026-12-06 · **Statut** : accepté (demande d'Antsa : « le corps humain n'est pas assez réaliste » ; son
  choix : tout dessiner nous-mêmes, sans télécharger de planches).
- **Avant** : des rectangles arrondis et un rond (ni épaules, ni coudes, ni doigts, ni cheveux).
- **Maintenant** (`bodyPaths`, `_BodyPainter` dans `app/lib/activities/explore.dart`) : un enfant vu de face, environ
  cinq à six têtes de haut ; cheveux, oreilles, visage, épaules, bras qui s'affinent, mains avec pouce et doigts,
  genoux, chaussettes, chaussures. Maillot, short et chaussures sont posés par-dessus la partie qu'ils couvrent.
- **Pourquoi pas plus réaliste** : les détails hors sujet font baisser l'apprentissage
  (https://doi.org/10.1007/s10648-020-09522-4) ; des illustrations épurées aident les jeunes lecteurs
  (https://pmc.ncbi.nlm.nih.gov/articles/PMC7522290/). Aucune étude directe sur l'anatomie à 5–10 ans : **Supposé**.
- **Toucher** : chaque main et chaque pied a sa propre zone élargie vers 48 dp ; le tronc passe avant les jambes.
  Partie déjà essayée : grise, avec une croix de chaque côté. Partie montrée : halo doré derrière elle.
- **Corrigé à l'essai** : `Path.combine` laissait des demi-lunes blanches aux articulations ; les formes d'une partie
  sont maintenant posées ensemble, même sens, remplissage « non nul » (`_together`).
- **Tests** (`body_test.dart`) : chaque partie se touche de chaque côté à trois tailles, zones élargies, corps dans
  sa zone, proportions.
- **Reste à tester** : sur la SM-X135G et la Pad 7, en paysage, avec des enfants de 4–5 ans. À faire ensuite :
  squelette, muscles et organes sur la même silhouette.
