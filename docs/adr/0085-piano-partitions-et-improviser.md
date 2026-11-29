# 0085 — Piano : « Mes partitions » et « Improviser »

- **Date** : 2026-11-29 · **Statut** : accepté (demande d'Antsa : « cours, exercices et entraînement comme dans les
  échecs ; accords, chansons, partitions, improvisation, très progressif »).
- **Mes partitions** (`core/songbook.dart`, `ui/piano_songs.dart`) : 4 airs du domaine public (Au clair de la lune,
  Ah ! vous dirai-je maman, Frère Jacques, Ode à la joie de Beethoven), mis en notes et harmonisés par l'app (do, fa,
  sol, la mineur). Trois niveaux : main droite ; avec la basse ; avec les accords. Un niveau s'ouvre avec deux étoiles
  au précédent. Partition qui défile, nom sous chaque note, accord écrit au-dessus, touches à jouer guidées en bleu
  (sauf 12 ans et plus). « Pas à pas » (l'app attend) ou « En mesure » (rythme compté) ; micro : la mélodie seulement.
  Étoiles : 3 sans erreur, 2 jusqu'à trois, 1 sinon ; jamais de punition.
- **Improviser** (`core/improv.dart`, `ui/piano_improv.dart`) : boucle d'accompagnement fabriquée par l'app (basse et
  accords, 84 à la noire) ; quatre étapes : cinq notes magiques (pentatonique), gamme de do, notes de l'accord (le
  conseil suit l'accord), blues en do sur douze mesures. Notes conseillées en bleu, accord en cours écrit en grand ; à
  la fin, un mot d'encouragement et « Réécouter mon improvisation ».
- **Vérifié** : `test/songbook_test.dart` (mesures justes, chaque note forte dans son accord, main gauche sous la droite :
  ces tests ont trouvé trois fautes d'harmonie, corrigées), `test/improv_test.dart` ; émulateur : liste, jeu pas à pas
  (notes vertes, guide), boucle lancée, accord affiché, retour après six notes.
- **Reste à tester** : Pad 7 et SM-X135G ; enfants ; mode « en mesure » au vrai piano.
