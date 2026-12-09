# 0111 — Piano : la pause qui remplit une mesure

- **Date** : 2026-12-09 · **Statut** : accepté (suite de l'ADR 0108, demande d'Antsa : continuer le piano).
- **Écriture** : « | s4 | » dans une cible de rythme avec chiffrage. La pause, seule entre deux barres, dure toute la
  mesure (2, 3 ou 4 temps selon 2/4, 3/4, 4/4). Ailleurs, « s4 » reste une pause de quatre temps après la note.
- **Source** : https://fr.wikipedia.org/wiki/Silence_en_musique (la pause, « silence durant toute une mesure »).
- **Partition** : la mesure vide a sa barre de chaque côté, la pause au milieu, son nom dessous (`measureRests`,
  `scoreLayout` rend la place des barres). Refusé au contrôle du contenu : deux mesures de silence de suite, ou un
  autre silence en début de mesure (il se dessinerait encore avant la barre).
- **Leçon** `rythme-pause-mesure` (CE1, après « pause et demi-soupir » et les mesures) : six rythmes en 2/4, 3/4, 4/4.
- **Vérifié** : émulateur, la pause entre ses deux barres, verte une fois passée, « pause » dessous ; l'étoile.
- **Reste à tester** : SM-X135G, Pad 7 ; frappé par un enfant (long silence, tolérance ±35 %) ; relecture professeur.
