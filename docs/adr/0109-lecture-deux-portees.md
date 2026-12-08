# 0109 — Piano : lire sur deux portées et lire des notes à la suite

- **Date** : 2026-12-08 · **Statut** : accepté (suite de l'ADR 0108, demande d'Antsa : continuer le piano).
- **Mode `lecture`** : comme `lire` (ni nom sous les notes, ni nom ou couleur sur les touches, sauf pendant le cours
  et la correction), mais plusieurs notes à la suite. Deux portées dès que les notes vont des deux côtés du do du
  milieu (règle `grandStaff`). Trois erreurs : on recommence avec de l'aide, comme pour un air.
- **Leçons** (CE1, après « Lire en clé de fa ») :
  - `lire-deux-portees` : notes déjà lues, do3–sol3 en clé de fa et do4–sol4 en clé de sol, mêlées ;
  - `lire-a-la-suite` : six notes de do4 à ré5, lues par l'écart avec la précédente. Source de l'ordre :
    https://1piano1blog.com/la-methode-rose-de-ernest-van-de-velde/ ; la méthode « par l'écart » : **Supposé**.
- **Lecture rapide** : ici, enchaîner sans s'arrêter. Une version chronométrée (sans punition) reste à faire.
- **Corrigé** (vu sur l'émulateur) : « Lire en clé de fa » disait le sol « sur la 1re ligne ». Or le sol lu (sol3)
  est dans l'interligne du haut, au-dessus du fa ; celui de la 1re ligne est sol2 (`bassStep`, test).
- **Vérifié** : les deux leçons sur l'émulateur ; la suite jouée juste donne l'étoile.
- **Reste à tester** : SM-X135G, Pad 7 ; au micro ; relecture par un professeur.
