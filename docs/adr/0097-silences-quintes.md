# 0097 — Piano : silences (soupir, demi-pause) et quintes main gauche

- **Date** : 2026-12-04 · **Statut** : accepté (suite de l'ADR 0096, demande d'Antsa : continuer le piano).
- **Silences** : dans les rythmes, « s1 » s'écrit soupir (vaut une noire) et « s2 » demi-pause (vaut une blanche),
  d'après https://fr.wikipedia.org/wiki/Silence_en_musique.
  - Un silence ne se frappe pas, mais il allonge l'attente avant la note suivante (`gapAfter`).
  - Il est dessiné sur la ligne, avec son nom dessous.
  - Jamais en premier ni en dernier : il n'y aurait pas d'écart à mesurer.
  - La forme du soupir est dessinée par l'app : **Supposé** lisible, à faire relire.
- **Quintes** : do-sol, sept demi-tons (https://fr.wikipedia.org/wiki/Quinte). La main gauche tient do-sol, fa-do ou
  sol-ré sous la mélodie.
  - Accompagnement choisi par l'app : **Supposé**.
  - Le test des deux mains accepte maintenant deux notes à gauche (une main, au plus une sixte), de fa2 à sol3.
- **Corrigé** (émulateur) : deux noms voisins sous la partition se touchaient (« ré » / « do-sol-mi »,
  « noire » / « demi-pause »). `scoreLayout` compte la moitié de chaque nom (test).
- **Vérifié** : les deux leçons jouées jusqu'à l'étoile sur l'émulateur.
- **Reste à tester** : SM-X135G, Pad 7 ; le rythme avec silences frappé par un enfant (tolérance ±35 %).
