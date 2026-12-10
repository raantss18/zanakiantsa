# 0117 — Piano : les notes piquées (staccato)

- **Date** : 2026-12-10 · **Statut** : accepté (demande d'Antsa : « Nuances et staccato »).
- **Source** : https://fr.wikipedia.org/wiki/Staccato : note raccourcie, détachée de la suivante ; un point au-dessus
  ou au-dessous de la tête, du côté opposé à la hampe. La page ne donne pas de durée chiffrée.
- **Écriture** : mode `staccato`, « mi4. » = note piquée. Contrôle : au moins une note piquée et une tenue.
- **À l'écran** : la note compte au **relâcher** (nouveau `onKeyUp` du clavier, Listener brut) : piquée si tenue
  < 250 ms, tenue si ≥ 400 ms (seuils **Supposés**, à régler avec un enfant). Sinon une phrase écrite dit quoi changer,
  et l'erreur compte comme une fausse note (trois → on recommence avec aide).
- **Son** : la touche relâchée s'éteint en 60 ms (moteur natif `stop`), comme l'étouffoir ; le modèle joue les notes
  piquées 140 ms.
- **Au vrai piano** (micro) : seule la note est vérifiée, pas la durée (**Reste à faire**).
- **Vérifié** : 533 tests ; émulateur, points sous les têtes (hampe en haut), frappe trop courte d'une note tenue
  → la phrase « Pas de point… », puis tenues + piquées justes → l'étoile.
- **Leçon** `staccato` (CE1, après la position de sol). **Reste à tester** : tablettes, enfant, professeur.
