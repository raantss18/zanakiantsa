# 0130 — Des dessins propres à Zanaka quand aucune image ne convient

**Statut** : accepté (2026-12-19, « continue la conception » : suite de l'ADR 0127).

**Contexte** : des leçons sans dessin (drapeau malgache, neurone…), une kabosy en guitare électrique, des images trop
vagues (puzzle, loupe) ; télécharger d'autres images demande l'accord d'Antsa à chaque fois.

**Décision** : l'app a ses propres dessins, `assets/art/zk-<nom>.svg`, écrits par `tool/dessins_zanaka.py` dans le
format que le crayon sait retracer (feuille 36 × 36, path, circle, ellipse, rotation par forme ; ADR 0127).
`build_content.dart` refuse toute autre forme ; `test/sketch_test.dart` vérifie les formes et la feuille. Premiers
dessins : drapeau de Madagascar, valiha, kabosy, trèfle de la radioactivité, cerveau, neurone, urne de vote ; puis
fraction, motif qui grandit, nombres premiers, propositions, connecteur, droite graduée (images trop vagues remplacées).
Sous la licence de l'app (`assets/art/LICENCE.txt`).

**Reste à tester** : tablettes, paysage ; valiha et kabosy à faire relire par un musicien malgache ; teintes du
drapeau (rouge et vert) reprises de Wikipédia, non vérifiées sur un texte officiel.
