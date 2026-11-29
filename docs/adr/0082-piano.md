# 0082 — Le piano : clavier à l'écran, dans l'ordre de la Méthode Rose

- **Date** : 2026-11-29 · **Statut** : accepté, première tranche (demande d'Antsa : « base-toi intégralement sur la
  méthode rose et trouve un moyen au-dessus » ; choix « clavier à l'écran + vrai piano au micro »).
- **Décision** :
  - Domaine `piano` (hors école, 5–18 ans) ; progression complète dans `docs/piano.md` : ordre des degrés de la Méthode
    Rose (Van de Velde, 1862–1951 : ordre des notions seulement, rien de copié), puis un niveau au-dessus (Czerny op.
    599, Petit livre d'Anna Magdalena Bach, Burgmüller op. 100, domaine public). Le nom de la méthode n'est pas affiché.
  - Activité `piano`, quatre modes : `trouver` (une note, toute octave ; le clavier ne commence pas toujours au même
    endroit), `suite`, `lire` (portée en clé de sol, jamais de nom sur les touches), `air` (phrase par phrase, puis
    l'air entier ; l'app attend la bonne note, trois erreurs → aide). Son de piano synthétisé par l'app.
  - Selon l'âge : jusqu'à 7 ans, couleur **et** nom sur chaque touche ; 8–11 ans, noms ; 12 ans et plus, noms seulement
    pendant le cours et la correction.
  - Tranche 1 : six leçons (trouver le do, do-ré-mi-fa-sol, position de do, Au clair de la lune, Frère Jacques, lire
    en clé de sol). **À venir** : rythmes, main gauche et clé de fa, position de sol, deux mains, puis l'écoute du vrai
    piano au micro (YIN sur l'appareil, rien d'envoyé).
- **Vérifié** : `test/piano_test.dart` (notes, portée, airs en cinq doigts, « lire » ne dit pas la note, clavier).
  **Reste à tester** : vraie tablette ; enfants ; avis d'un professeur de piano sur l'ordre.
