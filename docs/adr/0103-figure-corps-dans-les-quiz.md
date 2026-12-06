# 0103 — Le corps dessiné comme image des questions de sciences

- **Contexte** : plan de l'interface (TODO, accord d'Antsa du 2026-12-06 : tout dessiner nous-mêmes), point 2 « une
  image par leçon de sciences ». Les quiz digestion, cœur et souffle, effort et respiration n'avaient que du texte.
- **Décision** : nouveau type de figure `corps` (ADR 0078, `lib/activities/figure.dart`) qui reprend le corps de l'app
  (ADR 0099 à 0102) : `vue` organes, squelette ou bras, `montre` [parties], `plie` (bras). Fille si l'enfant est une
  fille (ADR 0100). Les parties montrées ont un anneau doré par-dessus le dessin, découpé à leur contour : il ne cache
  ni elles ni (posé dessous) leurs voisines. Pour les organes, on ne montre que le haut du corps (210 dp de haut), la
  question reste à l'écran. Les parties citées dans le contenu sont vérifiées par `build_content`.
- **Contenu** : 9 questions (digestion 4, cœur et souffle 3, effort et respiration 2). Seules des parties déjà
  proposées en réponse sont mises en valeur, pour ne pas donner la réponse.
- **Supposé** : une image qui montre l'organe dont parle la question aide à lire (principe de contiguïté, voir TODO
  « Réalisme ») ; non mesuré chez nos enfants.
- **Reste à tester** : tablettes réelles, paysage ; images pour sens, cellule, système nerveux (vues à dessiner).
