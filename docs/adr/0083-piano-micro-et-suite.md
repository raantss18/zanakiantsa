# 0083 — Piano : la suite de la méthode et le vrai piano écouté au micro

- **Date** : 2026-11-29 · **Statut** : accepté (choix d'Antsa : « clavier à l'écran + vrai piano au micro »).
- **Leçons** (16 en tout, ordre de `docs/piano.md`) : rythmes (noire et blanche ; ronde et blanche pointée ; croches),
  main gauche en position de do grave, air à la main gauche, position de sol, Frère Jacques en position de sol (airs
  transposés : `air@sol4`), lire de sol à ré, clé de fa, dièses. Rythme : n'importe quelle touche, au tempo de l'enfant
  (médiane des écarts), tolérance ±35 % (**Supposé**, à mesurer).
- **Micro** : bouton « Jouer sur mon vrai piano ». Explication pour le parent, puis la permission d'Android
  (`docs/conformite.md` §5). PCM 16 bits à 22 050 Hz dans `MainActivity`, analysé dans l'app : attaque (le volume
  bondit), puis hauteur par YIN (de Cheveigné & Kawahara, JASA 2002, doi:10.1121/1.1458024) sur le paquet suivant, note
  la plus proche à ±50 cents ; l'octave ne compte pas. Les sons joués par l'app sont ignorés pendant qu'ils sonnent.
  Rien n'est enregistré ni envoyé.
- **Vérifié** : `test/pitch_test.dart` (do3 à do6 retrouvés sur le son de piano de l'app, rien dans le bruit, une note
  par attaque) ; `test/piano_test.dart`. **Reste à tester** : un vrai piano devant la tablette (accordage, bruit,
  pianos droits) ; deux mains ensemble, accords, gammes et le niveau au-dessus restent à écrire.
