# 0084 — Piano : la partition avec le nom sous chaque note, en paysage

- **Date** : 2026-11-29 · **Statut** : accepté (demande d'Antsa, après l'essai sur sa Pad 7 : « directement en partition
  avec la note en dessous, en mode paysage avec un piano assez petit mais lisible ; un moyen visuel très efficace »).
- **Décision** :
  - Les exercices du piano (suites, airs, rythmes) montrent une vraie partition (`ScorePainter`) : portée, clé de sol ou
    de fa, notes à leur vraie durée (noire, blanche, ronde, croche, blanche pointée), dièses, lignes supplémentaires, et
    le nom écrit sous chaque note (couleur douce jusqu'à 7 ans ; à 12 ans et plus, seulement au cours et à la
    correction). La note à jouer est entourée de bleu avec une flèche au-dessus, les notes jouées passent au vert (✓),
    une erreur au rouge ; la portée défile pour garder la note à jouer en vue. Rythme : une seule ligne.
  - Pendant un exercice de piano, l'app passe en paysage (le reste reste en portrait) ; la bulle de texte va au-dessus,
    la partition et un clavier plus bas prennent toute la largeur, les deux boutons à droite de la partition.
  - Au piano, plus de musique de fond, et la voix ne parle que si l'on touche le haut-parleur (demande d'Antsa).
- **Vérifié** : `test/piano_test.dart` (partition dessinée : airs, main gauche, rythme, étroite et large) ; Pad 7 d'Antsa
  en fenêtre flottante : paysage, partition et clavier entiers à l'écran.
- **Reste à tester** : Pad 7 en plein écran ; Samsung SM-X135G ; téléphone en paysage.
