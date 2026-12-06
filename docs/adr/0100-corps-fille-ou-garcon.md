# 0100 — Corps humain : une fille pour une fille, un garçon pour un garçon

- **Date** : 2026-12-06 · **Statut** : accepté (demande d'Antsa : « si c'est une fille je veux une fille, sauf quand il
  est nécessaire d'étudier un garçon ou une fille »).
- **Règle** : les personnages qui représentent le corps suivent le genre de l'enfant saisi par le parent
  (`AppState.boy`) ; genre inconnu : le garçon, comme avant. Une leçon qui doit montrer un sexe précis (par exemple la
  reproduction) le fixe elle-même, quel que soit l'enfant.
- **Fait** (`BodyPainter(girl:)`, `app/lib/activities/explore.dart`) : mêmes zones à toucher, mêmes proportions ; la
  fille a les cheveux longs jusqu'aux épaules (le cou reste visible et touchable) et un maillot violet.
- **Supposé** : cheveux longs et couleur du maillot suffisent à lire « une fille » ; pas de jupe ni de rose, pour ne
  pas forcer le trait.
- **Tests** : le dessin fille et garçon dans trois états (rien, parties essayées, tout essayé) sans erreur ; image
  lue à l'œil (`--dart-define=BODY_PNG=<dossier>`).
- **Reste à tester** : dans l'app avec un profil fille (l'émulateur a un profil garçon) ; sur les tablettes. À
  appliquer aux prochains personnages (squelette, muscles, organes).
