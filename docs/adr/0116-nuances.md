# 0116 — Piano : les nuances (piano, forte, crescendo, decrescendo)

- **Date** : 2026-12-10 · **Statut** : accepté (demande d'Antsa : « Nuances et staccato »).
- **Source** : https://fr.wikipedia.org/wiki/Nuance_(musique) : p piano = doux, f forte = fort ; crescendo (cresc.)
  plus fort, deux traits qui s'ouvrent ; decrescendo (decresc.) l'inverse ; au-dessus ou au-dessous de la portée.
- **Choix** : un écran tactile ne mesure pas la force d'une frappe (pression non fiable, **Supposé**) : la nuance se
  reconnaît **à l'oreille**. L'app joue la phrase, l'enfant touche le signe (dessiné + nom + sens, jamais la couleur
  seule). Le signe s'écrit sous la portée une fois trouvé.
- **Mode** `nuance` : « p », « f », « < », « > », puis la phrase facultative (do4 ré4 mi4 fa4 sol4 par défaut) ;
  leçons `nuances-piano-forte` (CP), `nuances-crescendo` (CE1).
- **Volume** : moteur natif avec gain ; p = 0,25 du forte (≈ −12 dB, réglé à l'oreille, **Supposé**) ; soufflet
  géométrique de 0,25 à 1.
- **Reste à tester** : SM-X135G et Pad 7 (la différence s'entend-elle au haut-parleur ?), au vrai piano (micro
  pas utilisé ici), relecture professeur.
- **Vérifié** : 533 tests ; émulateur, soufflet et p dessinés, mauvaise réponse marquée « Pas celle-ci » + croix,
  bonne → l'étoile. Partition vide corrigée (index −1 du défilement), protégée par un test.
