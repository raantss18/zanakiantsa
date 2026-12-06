# 0105 — Une charte d'illustration unique

- **Contexte** : plan de l'interface (TODO, point 3), « enchaine les deux » d'Antsa (2026-12-06). Six vues dessinées
  (ADR 0099 à 0104) sont nées une à une ; il faut une règle commune avant les suivantes.
- **Décision** : `docs/design.md` § 8 : dessins de l'app seulement, un système à la fois, personnage selon l'enfant,
  trait et palette fixés, pas de légende sur le dessin (le nom se dit au toucher), états anneau doré / gris + croix,
  zones de 48 dp testées, figures ≤ 220 dp.
- **Vérifié** : les couleurs et épaisseurs reprennent celles du code actuel (`inside.dart`, `arm.dart`, `face.dart`,
  `cell.dart`).
- **Supposé** : schéma épuré préférable au réalisme (sources citées au § 8, aucune étude directe sur 5–10 ans).
- **Reste à tester** : contraste mesuré de chaque partie avec `app/tool/contrast.py`.
