# 0102 — Les muscles : un bras qu'on plie avec le doigt

- **Contexte** : Antsa, « Continue les muscles » (2026-12-06). Programme de CE2 2026 (annexe 1, « Croissance et
  mouvement ») : « modéliser un mouvement de flexion/extension » ; « l'élève identifie les muscles qui permettent de
  plier (le biceps), et de tendre (le triceps) le bras ». Un corps de face ne montre pas le triceps (il est derrière).
- **Décision** : vue `bras` de l'activité `corps` (`lib/activities/arm.dart`) : le bras vu de côté, dessiné par l'app.
  Glisser le doigt plie ou tend l'avant-bras autour du coude (0 à 130°) ; le muscle qui se contracte raccourcit et
  gonfle sous la peau (biceps plié, triceps tendu). On touche biceps, triceps, humérus, os de l'avant-bras, coude
  (anneau, rond de 48 dp). Leçon `muscles-bras` (CE2, 11 questions), avant le quiz `muscles-articulations`.
- **Supposé** : attaches simplifiées (biceps sur l'avant-bras juste après le coude, triceps sur la pointe du coude),
  connaissance anatomique courante, pages non relues ; un bras seul n'a ni fille ni garçon (ADR 0100 sans objet).
- **Reste à tester** : le geste sur les tablettes réelles et en paysage ; des enfants de CE2.
