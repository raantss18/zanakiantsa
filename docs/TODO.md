# TODO — Zanak'i Antsa

> Une seule liste, tenue à jour à chaque tâche. Statuts : ✅ fait · 🔄 en cours · ⏳ à faire · ❓ décision d'Antsa.
> Une tâche n'est ✅ qu'après tests + essai réel sur les tablettes (`CLAUDE.md`).

## 🔄 2026-12-12 — QCM bloqués, nouveau nom Zanaka, poster B-Fianarana (demandes d'Antsa)

- ✅ « Même avec la bonne réponse, ça bloque » : cause trouvée sur l'émulateur. Depuis la 1.3.6, le cours d'une notion
  nouvelle restait figé (dessin qui remontait l'activité, démonstration effacée, « J'ai compris » jamais affiché).
  Corrigé à la cause, plus : attente de la voix plafonnée à 3–12 s avec bouton « Suivant », réponses acceptées pendant
  l'aide, question qui ne se prépare pas sautée (ADR 0128, `test/answer_flow_test.dart`, 561 tests). Vérifié sur
  l'émulateur (cours, « J'ai compris », bonne réponse pendant l'aide). ⏳ « Suivant » pas vu à l'écran (pas de voix
  française sur l'émulateur, le bravo finit trop vite) ; ⏳ SM-X135G et Pad 7. Publié en 1.3.9 (build 2055) le 2026-12-12.
- ✅ Nom visible **Zanaka** (ADR 0129) : icône, titre, logo-texte refait, phrases, site, versions ; identifiants
  inchangés pour les mises à jour. Logo vu sur l'émulateur. Publié en 1.3.9 ; ⏳ nom sous l'icône après mise à jour.
- ✅ Poster Zanaka × B-Fianarana, `design/poster/` (1080 × 1350 et ×2 pour l'impression, `poster.py`), code QR vérifié.
  Refait le même jour (demande d'Antsa) : logo de B-Fianarana pris sur sa page Facebook en tête, bandeau « Ce que
  B-Fianarana apporte à Zanaka » (sa méthode, 501 leçons, apprendre autrement).

## 🔄 2026-12-11 — Leçons dessinées à la main, dans l'esprit des vidéos de B-Fianarana (demande d'Antsa)

Demande : analyser les vidéos du dossier `videos/` (hors Git), s'en inspirer pour nos cours, trouver un moyen léger de
proposer ce genre de dessin à chaque leçon, dans tous les domaines ; citer B-Fianarana comme collaborateur.
- ✅ 13 fichiers vus (12 sujets, le cylindre est en double) : dessin au trait qui se trace peu à peu, bulle de titre,
  un personnage, couleurs seulement pour l'essentiel, musique sans voix, 16 à 98 s. Sujets : ensembles de nombres,
  proverbes malgaches (2), objets de la cuisine en anglais, guerre de 1914-1918, secteur circulaire, éléments
  chimiques, cylindre et calotte sphérique, philosophes, carrés de tête, récurrence, cercle et ellipse.
- ✅ Poids mesuré : une image clé en WebP 18 à 36 Ko ; une vidéo de 16 s sans son recompressée en AV1 71 Ko (875 Ko
  à l'origine).
- ✅ Choix d'Antsa : tracés rejoués (ADR 0126). Fait le 2026-12-11 : format `<id>.trace.json`, lecteur dans le cours
  (le dessin se trace pendant l'idée, « Dessin : auteur » dessous), page `site/atelier/` pour dessiner et télécharger
  le tracé. 549 tests (7 nouveaux) ; essai de bout en bout sur l'émulateur avec un tracé d'essai (retiré ensuite) ;
  publié en 1.3.6, page atelier en ligne, ⏳ tablettes, ⏳ paysage.
- ✅ Choix d'Antsa : l'app anime ses propres dessins sur tous les cours (ADR 0127, 2026-12-11). 499 leçons sur 512 ont
  une à trois images qui se tracent (contour au crayon, puis couleur) pendant l'idée du cours. Sans dessin : 7 leçons
  d'anglais sans « idee » (animals, body, colours, family, feelings, numbers, toys), dessin-libre, et 5 leçons sans
  image qui convienne (madagascar-symboles, organes-corps, regimes-totalitaires, radioactivite, systeme-nerveux).
  555 tests ; « Les étapes de la vie » vérifiée sur l'émulateur ; publié en 1.3.6 (build 2052) le 2026-12-11, ⏳ tablettes, ⏳ paysage,
  ⏳ relire les choix d'images (plusieurs leçons abstraites n'ont qu'une image générique : loupe, puzzle, livre).
- ✅ Réponses d'Antsa (2026-12-12) : page « B-Fianarana » (école, « Apprendre autrement »),
  https://www.facebook.com/profile.php?id=61583697775959 ; tous les droits sur les vidéos et leurs musiques ; sujets
  sensibles (ruban du sida, caricatures de proverbes) réservés au collège et au lycée.
- ✅ 2026-12-12 : B-Fianarana cité comme collaborateur des leçons dessinées dans l'app (Réglages parents, « Crédits »),
  sur le site (pied de page) et sur la page atelier. Publié dans l'app en 1.3.8 (build 2054) le 2026-12-12.
- ⏳ Ensuite : premier vrai dessin de B-Fianarana sur une leçon (sujets sensibles : collège et lycée seulement) ;
  dessiner les images qui manquent pour les leçons abstraites (suite : loupe, puzzle, livre génériques).
- ✅ 2026-12-19 (« continue la conception ») : dessins propres à Zanaka (ADR 0130, `tool/dessins_zanaka.py`) :
  drapeau de Madagascar, valiha, kabosy, trèfle de la radioactivité, cerveau, neurone, urne. Les leçons
  madagascar-symboles, regimes-totalitaires, radioactivite, systeme-nerveux ont enfin un dessin ; la kabosy n'est plus
  une guitare électrique. organes-corps garde son schéma interactif (ADR 0101). 562 tests ; système nerveux vérifié sur
  l'émulateur (crayon puis couleur, cerveau puis neurone). Publié en 1.4.0 ; ⏳ tablettes, ⏳ paysage.
- ✅ 2026-12-19 (« Vas-y continue la conception ») : six dessins de plus à la place d'images trop vagues (puzzle,
  loupe, gâteau, thermomètre) : fraction (disque en quarts, 7 leçons), motif qui grandit (partie fixe en bleu, ajouts
  en orange, 2 leçons), nombres premiers (12 en rectangle, 7 en ligne), propositions (principale et subordonnée,
  5 leçons), connecteur (deux idées et un pont, 2 leçons), droite graduée (3 leçons). 20 leçons en tout ; 562 tests ;
  fractions et motif vérifiés sur l'émulateur. Publié en 1.4.0 ; ⏳ tablettes, ⏳ paysage ; ⏳ restent sur des images
  générales : contre-exemple, produit nul, ×10/100/1000, modaux, questions en how (loupe), relatifs (thermomètre, juste).
- ✅ Les 13 dessins Zanaka publiés en 1.4.0 (build 2056) le 2026-12-20 ; site à jour. ⏳ essai sur la SM-X135G et le Pad 7.

## 🔄 2026-12-10 — Enrichir d'autres domaines (demande d'Antsa) — 1.3.5 publiée (build 2051) le 2026-12-11

- ✅ La musique au collège (ADR 0119) : « Les mots du tempo » (6e), « Les grandes périodes de la musique » (5e),
  « Protéger ses oreilles » (4e, repères INRS du travail). 537 tests ; leçon des périodes vérifiée sur l'émulateur ;
  publié en 1.3.4, ⏳ tablettes, ⏳ relecture par un professeur de musique.
- ⏳ Musique en 3e : droits d'auteur, domaine public, licences Creative Commons, sons libres (programme du cycle 4),
  bloqué tant que les articles du Code de la propriété intellectuelle ne sont pas lus sur Légifrance.
- ✅ « Logique et données » en 5e (ADR 0120) : « Écrire une formule avec une lettre », « Une égalité est-elle vraie ? »,
  « Le contre-exemple » (programme de maths du cycle 4). 537 tests ; formules vérifiées sur l'émulateur (tables
  dessinées, explication d'une erreur, étoile) ; publié en 1.3.4, ⏳ tablettes, ⏳ relecture par un professeur de maths.
- ✅ Sciences du CM (ADR 0121) : « Les ombres et la lumière » (CM1), « Les phases de la Lune » (CM1, nouveau dessin de
  Lune vu de Madagascar), « Peser et mesurer un volume » (CM2). 539 tests ; Lune vérifiée sur l'émulateur (dessin,
  explication d'une erreur) et les huit phases dessinées au nord et au sud ; publié en 1.3.4, ⏳ tablettes,
  ⏳ relecture par un professeur des écoles.
- ✅ Sciences du CE2 (ADR 0122) : « De la graine au fruit », « Larves, métamorphoses et mues », « Ailes, pattes et
  nageoires ». 539 tests ; leçon des larves vérifiée sur l'émulateur (image, explication d'une erreur) ; publié en
  1.3.4, ⏳ tablettes, ⏳ relecture par un professeur des écoles.
- ✅ Échecs, règles (ADR 0123, 2026-12-11) : « Noter les coups » (6e), « Pièce touchée, pièce jouée » (5e), « Quand la
  partie est nulle » (3e), d'après les Règles FIDE. 542 tests (pat, deux rois seuls, Cf3, dxe5, O-O) ; leçon des nulles
  vérifiée sur l'émulateur (échiquier, explication d'une erreur, étoile) ; publié en 1.3.5, ⏳ tablettes, ⏳ relecture
  par un joueur de club.
- ✅ Musique à l'école (ADR 0124, 2026-12-11) : « Ma voix pour chanter » (CE1), « Les formes : ABA et rondo » (CM1),
  « Chanter à plusieurs » (6e). 542 tests ; leçon des formes vérifiée sur l'émulateur (cours, explication d'une erreur,
  étoile) ; publié en 1.3.5, ⏳ tablettes, ⏳ relecture par un professeur de musique.
- ❓ Dessin : des quiz sur les couleurs (mélanges, couleurs chaudes et froides, complémentaires) sont possibles, mais le
  domaine s'ouvre directement sur la planche à dessin (ADR 0065) : il faudrait une carte « Les couleurs » dans son
  accueil. À décider par Antsa.
- ✅ Échecs au lycée (ADR 0125, 2026-12-11) : « La pendule d'échecs » (2de), « Coup illégal : que se passe-t-il ? »
  (1re), « En tournoi : cadences et bonne conduite » (terminale), d'après les Règles FIDE. 542 tests ; leçon de la
  pendule vérifiée sur l'émulateur (cours, question, démonstration) ; publié en 1.3.5, ⏳ tablettes, ⏳ relecture par
  un arbitre de club.
- ✅ 2026-12-12 (« continue d'enrichir ») : musique de Madagascar, deux leçons. CM1 « Les instruments de Madagascar »
  (valiha, marovany, kabosy, sodina) ; 5e « Hiragasy et tsapiky » (Hautes Terres et public qui juge, Tuléar, UNESCO
  2023 et 2025, origines indonésiennes de la valiha). Sources : Wikipédia (le salegy est écarté : sa page n'a pas de
  sources). 555 tests ; CM1 vérifiée sur l'émulateur (dessin, question). Publié en 1.3.7 (build 2053) le 2026-12-12, ⏳ relecture par un musicien
  malgache, ⏳ image : une guitare électrique dessine la kabosy faute de mieux.
- ⏳ Suivants possibles : musique en 3e (droit d'auteur, bloqué : Légifrance illisible d'ici) ; d'autres domaines à
  regarder classe par classe.

## 🔄 2026-12-06 — Interface : corps humain plus réaliste, modernisation, convivialité pédagogique (demande d'Antsa)

Demande : « le corps humain n'est pas assez réaliste », et beaucoup d'autres écrans à étudier pour moderniser.

**Constat (émulateur, 2026-12-06)** : le corps de `corps-parties` est fait de rectangles arrondis (ni coudes, ni
genoux, ni doigts) ; les 50 leçons de `content/nature` n'ont aucune image (digestion, cœur, sens : texte seul) ;
toutes les illustrations sont des émojis Twemoji.

**Étude (sources lues le 2026-12-06)** :
- Planches libres : LadyofHats sur Wikimedia Commons, SVG, domaine public (squelette, digestif, respiratoire) ;
  Servier Medical Art, CC BY 4.0, PNG/PPTX (https://smart.servier.com/using-smart-images-what-you-can-do) ;
  NIH BioArt (https://bioart.niaid.nih.gov/terms). Écartés : OpenStax (non commercial), unDraw (pas de redistribution).
- Réalisme : aucune étude directe 5–10 ans sur l'anatomie trouvée. Les détails hors sujet font baisser
  l'apprentissage (https://doi.org/10.1007/s10648-020-09522-4) ; illustrations épurées meilleures chez les lecteurs
  débutants (https://pmc.ncbi.nlm.nih.gov/articles/PMC7522290/). **Supposé** : silhouette d'enfant crédible, puis
  schémas semi-réalistes épurés, un système à la fois ; pas de photoréalisme médical.
- 3D : paquets Flutter en WebView ou « pre-1.0 », non testés sur la SM-X135G : repoussé.

**Plan (accord d'Antsa le 2026-12-06 : tout dessiner nous-mêmes, aucun téléchargement)** :
1. 🔄 Corps humain : ✅ 2026-12-06 (ADR 0099) silhouette d'enfant dessinée par l'app (choix d'Antsa : « Dessine »,
   rien de téléchargé) : cheveux, visage, épaules, mains avec doigts, genoux, chaussures ; vérifié sur l'émulateur
   (portrait, deux densités), ⏳ tablettes, ⏳ paysage, **publié en 1.2.7** (build 2043, 2026-12-06). ✅ 2026-12-06 (ADR 0101, « continue la conception
   d'abord ») : squelette (leçon CP `squelette-articulations` : crâne, colonne, côtes, bassin, os des bras et des
   jambes, 6 articulations) et organes (leçon CM2 `organes-corps` : cerveau, bouche, œsophage, poumons, cœur, foie,
   estomac, intestin grêle, gros intestin), sur la même silhouette, fille ou garçon ; essayés sur l'émulateur
   (portrait : erreur grisée + croix, bonne réponse = étoile), ⏳ tablettes, ⏳ paysage, **publié en 1.2.7** (build 2043, 2026-12-06). ✅ Muscles
   (ADR 0102, « Continue les muscles ») : leçon CE2 `muscles-bras`, un bras vu de côté qu'on plie au doigt, le
   biceps gonfle plié, le triceps tendu ; essayé sur l'émulateur (glisser, erreur, étoile), ⏳ tablettes, ⏳ paysage, ✅ appareil reproducteur (ADR 0106, « enchaine les deux ») : leçon CM2
   `appareil-reproducteur`, les deux appareils côte à côte ; essayée sur l'émulateur (erreur grisée + croix, étoile),
   ✅ paysage (émulateur, sw601, 2026-12-07 : question à gauche, dessin à droite, erreur grisée + croix, étoile ;
   `docs/captures/paysage-0106.png`), ✅ présentation validée par Antsa (« Oui, continue », 2026-12-07),
   ⏳ tablettes, ⏳ relecture enseignant, **publié en 1.2.8** (build 2044, 2026-12-07).
   ✅ 2026-12-06 (ADR 0100, demande d'Antsa) : une fille quand l'enfant est une fille (cheveux longs, maillot violet),
   un garçon sinon ; une leçon qui doit montrer un sexe précis le fixera elle-même. Vérifié par tests et image,
   ✅ vu dans l'app avec un profil fille (émulateur, 2026-12-06), ⏳ tablettes, **publié en 1.2.7** (build 2043, 2026-12-06). Règle à suivre pour tous les prochains personnages.
2. 🔄 Une image par leçon de sciences de la nature. ✅ 2026-12-06 (ADR 0103, « continue ») : figure `corps` dans les
   quiz, organes entourés d'un anneau doré, fille ou garçon : digestion (4 questions), cœur et souffle (3), effort et
   respiration (2) ; essayé sur l'émulateur (profil fille, portrait), ⏳ tablettes, ⏳ paysage, **publié en 1.2.7** (build 2043, 2026-12-06).
   ✅ 2026-12-06 (ADR 0104, « Continue à dessiner ») : sens (la leçon de MS se joue en touchant un visage dessiné,
   fille ou garçon), système nerveux (vue `nerveux`, 3 questions), cellule (figure `cellule`, 5 questions) ; essayé sur
   l'émulateur (sens : erreur grisée + croix, étoile ; cellule affichée), ⏳ tablettes, ⏳ paysage, **publié en 1.2.7** (build 2043, 2026-12-06).
3. ✅ 2026-12-06 (ADR 0105, « enchaine les deux ») : charte d'illustration dans `docs/design.md` § 8 (règles, états, palette,
   liste avant chaque nouveau dessin). ✅ 2026-12-07 (ADR 0107, « Oui, continue ») : contraste mesuré, os, anneau doré,
   paroi, vacuole et vessie corrigés, gardé par `test/contrast_test.dart`, **publié en 1.2.8** (build 2044). ⏳ Tablettes.
4. 🔄 Revue des autres écrans, un par un, captures à l'appui. 2026-12-07 (« Revue des écrans »), tablette B en paysage
   (émulateur, sw601) : accueil, tout explorer, album, bibliothèque, mondes, menu d'un domaine, carte, choisir ma
   leçon, je sais déjà, séances (lire, vivant), intros (dessin, piano), vidéos, porte et espace parent.
   ✅ Écran « Bravo » : en paysage, message à gauche et boutons à droite (« Continuer » et « Accueil » étaient coupés en
   bas), `test/end_card_test.dart`, `docs/captures/revue-bravo-paysage.png`.
   ✅ « Ma carte » : noms d'étapes coupés (« Comment se déplacent les ani… ») ; étiquette de 190 dp et 4 lignes sur tablette,
   3 sur téléphone, étapes plus espacées ; `test/progress_map_label_test.dart` mesure les 470 noms dans la vraie police.
   ✅ Pas un défaut : le bouton « passer » sur le coin du dessin n'existe que dans les versions d'essai (DEV_SKILL).
   ✅ 2026-12-07 (« vas-y continue ») : même revue en portrait (format SM-X135G) et au format téléphone (1080 × 2400, 440,
   texte à 115 %). Corrigé, un test chacun : activité collée à gauche en portrait (`play_scroll_center_test`) ; chiffre
   essayé seulement gris → pastille ✕ (`number_button_tried_test`) ; « 0 minute », « 0 étape » (`singular_test`) ;
   « Lire et écrire » coupé en « Lire et » sur la carte d'accueil (`home_name_width_test`) ; série seule écrite « 2 » →
   « 2 jours » (`streak_label_test`) ; syllabes 1 à 4 sur une rangée au téléphone (`syllable_buttons_test`) ;
   « 0 / 109 » sur deux lignes dans l'espace parent (`domain_bar_test`) ; « Reprendre où tu t'es arrêté » → « là où tu
   en étais » (sans accord). Syllabes en paysage : centrées à côté de la consigne. Captures : `docs/captures/revue-*.png`.
   ✅ Publié en 1.2.9 le 2026-12-08. ⏳ Essai sur les vraies tablettes.

## 🔄 2026-11-29 — Innover : niveaux, âges, piano, carte, révision, bilan (demandes d'Antsa)

✅ **Publié en 1.2.1** (build 2037) le 2026-11-29 : tout ce qui est ✅ ici. Site vérifié (domaine Piano, textes du micro et des classes).

### Ce qu'Antsa a demandé (dans l'ordre)

1. Leçons ouvertes : à partir de la classe d'en dessous et la sienne ; au-dessus, débloquées au fur et à mesure.
2. Approches différentes selon l'âge (5 ans ≠ 12 ans) pour les domaines hors école.
3. Plus d'aigu/grave pour un enfant de 10 ans.
4. Cours de piano basé sur la Méthode Rose, puis un niveau au-dessus ; clavier à l'écran + vrai piano au micro.
5. Innovations choisies : carte de progression, révision espacée intelligente, bilan hebdomadaire pour les parents.
6. Mettre le site à jour.
7. Tester sur la Xiaomi Pad 7 d'Antsa (débogage sans fil).
8. Micro : l'app écoutait sa propre voix, le fa n'était pas reconnu → optimiser très efficacement.
9. Piano « de la base au plus avancé » : accords, chansons, partitions, improvisation, très progressif ; cours,
   exercices et entraînement comme aux échecs.
10. Tout noter clairement ici.

### Fait (✅) et vérifié

- ✅ **Niveaux** (ADR 0081) : un CM1 voit le CE2 et le CM1 ; la classe au-dessus s'ouvre quand tout ce qui est en
  dessous est acquis, puis la suivante ; « Choisir ma leçon » montre la classe suivante fermée (« Bientôt »).
  Vérifié : tests ; émulateur (GS : MS et GS ouvertes, CP fermé).
- ✅ **Aigu/grave à 10 ans** : disparaît avec la nouvelle règle (test `floor_test.dart`).
- ✅ **Piano, 16 leçons** (ADR 0082, 0083) : trouver le do ; do-ré-mi-fa-sol ; noire et blanche ; position de do ;
  Au clair de la lune ; Frère Jacques ; lire en clé de sol ; main gauche ; air à la main gauche ; position de sol ;
  Frère Jacques en sol ; ronde et blanche pointée ; lire de sol à ré ; clé de fa ; dièses ; croches.
  Clavier à l'écran, son de piano fabriqué par l'app ; selon l'âge, couleurs + noms (≤ 7 ans), noms (8–11), noms au
  cours seulement (12+). Vérifié : tests ; émulateur ; Pad 7 (« Trouver le do » réussi).
- ✅ **Micro du vrai piano** : bouton « Jouer sur mon vrai piano », explication pour le parent avant la permission,
  rien d'enregistré ni envoyé. Corrigé après l'essai d'Antsa : la voix et les sons de l'app ne sont plus entendus,
  notes liées (mi → fa) reconnues, une note par attaque, bruit de la pièce suivi. Vérifié : 9 tests de détection ;
  Pad 7 : permission accordée par Antsa, do reconnu.
- ✅ **Site** : textes fixes à jour (piano, micro sans enregistrement, ouverture des classes) ; le domaine Piano
  s'affichera seul à la publication.
- ✅ **Pad 7 d'Antsa** : mise à jour 1.1.3 → version de travail sans désinstaller (progression gardée, nouvelle clé).

- ✅ **Micro, suite des essais avec Antsa** (piano d'un téléphone) : le micro vérifie la note attendue (même faible,
  sans graves, à une autre octave) ; une autre note ne compte que sur une vraie attaque. Antsa : « C'est bon ».
- ✅ **Au piano, l'app se tait** (demande d'Antsa) : pas de musique de fond ; la voix parle seulement si l'on touche
  le haut-parleur.
- ✅ **Partition en paysage** (ADR 0084, demande d'Antsa) : vraie partition, nom sous chaque note, note à jouer entourée
  et fléchée, notes jouées en vert ; paysage pendant le piano, clavier plus petit sur toute la largeur. Vérifié sur la
  Pad 7 (fenêtre flottante).

- ✅ **Son du piano plus agréable et sans retard** (ADR 0086, signalé par Antsa) : moteur natif à faible latence, son
  de corde frappée plus riche. Antsa : « Mieux, ça va ».

- ✅ **Mes partitions** et **Improviser** (ADR 0085) : 4 airs en 3 niveaux (main droite, basse, accords), étoiles,
  guide bleu ; boucle d'accompagnement et 4 étapes d'improvisation (pentatonique, gamme, notes de l'accord, blues).
  Vérifié : tests, émulateur.

### À vérifier par Antsa (sur la Pad 7)

- ⏳ Rejouer do-ré-mi-fa-sol avec « Jouer sur mon vrai piano » : plus de fausse note ? le fa reconnu ?
- ⏳ Les leçons de rythme au doigt (tolérance ±35 % à régler si trop dur ou trop facile).

### À faire, par priorité

00. ✅ **Une interface par tranche d'âge sur l'accueil** (ADR 0090, demande d'Antsa du 2026-11-29) :
    - **5 à 10 ans** : monde enfantin et studieux, écritures manuscrites, thèmes comme aujourd'hui (robots, poupées…) ;
    - **11 à 14 ans** : interface d'adolescent, plus attirante pour cet âge, moins de son, thèmes plus mûrs mais toujours
      pédagogiques ; temps de jeu réglable jusqu'à 3 h ;
    - **15 ans et plus** : interface de jeune, pas de lecture vocale si possible, thèmes plus technologiques et studieux ;
      proposer de ne pas limiter le temps ; plus de thèmes à explorer chaque jour.
    Contraintes d'Antsa : moyen pédagogique et visuel, ne rien casser, pas de fautes ni d'incohérence, poser des
    questions si nécessaire. Aujourd'hui : 3 tranches ≤ 7 / 8-11 / 12+ (ADR 0066) — à remplacer par 5-10 / 11-14 / 15+.
    Choix d'Antsa : 5-10 garde les mondes enfantins ; 11-14 prend mission Mars, studio, tour du monde ; 15+ reçoit
    3 nouveaux mondes technologiques (expédition, laboratoire, océan retirés) ; 5-10 : titres et accueil en cursive,
    questions en script lisible ; temps : jusqu'à 3 h pour les 11-14, « Sans limite » proposé (pas imposé) aux 15+ ;
    activités par jour : 3 (5-10), 4 (11-14), 6 (15+).
    ✅ Fait : tranches 5-10 / 11-14 / 15+, trois mondes technologiques pour les 15+ (labo de code, station orbitale,
    centre de recherche), cursive de 5 à 10 ans, son par défaut selon l'âge, temps jusqu'à 3 h et « Sans limite »
    proposé, 3/4/6 activités. Vérifié sur l'émulateur à 5, 11 et 16 ans. ⏳ Tablette. ✅ « Reprendre » se
    cache si la leçon n'est plus dans le niveau de l'enfant ou n'existe plus (2026-11-30, 385 tests verts).

0. 🔄 **Histoire-géographie** (demande d'Antsa du 2026-11-29) : histoire et géographie **de Madagascar, de l'Afrique,
   de l'océan Indien et du monde** plutôt que de la France. Choix d'Antsa : garder l'ordre par classe ; en français
   avec les noms malgaches ; thèmes : histoire de Madagascar, géographie de Madagascar, Afrique et océan Indien, monde.
   Sources : `docs/sources-madagascar.md` (ADR 0087). ✅ Tranche 1 (géographie) : Madagascar sur une carte (CE1),
   animaux et plantes (CE2), relief-fleuves-climat (CM1), Afrique et océan Indien (CM2), régions-population-voisins (3e,
   24 régions) ; « la France sur une carte » et « la France et l'outre-mer » retirées. ✅ Tranche 2 (histoire) :
   peuplement et royaumes (5e), royaume au XIXe (4e), symboles de la République (3e), colonisation-1947-indépendance
   (1re), économie (1re), Républiques depuis 1960 (Tle), empires d'Afrique (2de), UA-SADC-océan Indien (Tle) ; 8 leçons
   françaises retirées ; métropolisation sans la France. ⏳ Exemples d'Antananarivo (chiffres à sourcer) ; relecture
   par un enseignant malgache. ✅ **Tranche 3** (2026-12-09, « complète les cours », ADR 0112) : 9 leçons, CP à 5e (avant-après,
   autrefois, Préhistoire, habiter, se déplacer, inventions, Grèce-Rome, littoral, océan Indien) ; vérifié sur l'émulateur,
   publié en 1.3.1 le 2026-12-09, ⏳ tablettes. Plan d'origine :
   - **Remplacer** (même classe) : `france-carte` (CE1) → Madagascar sur une carte ; `france-outre-mer` (3e) → les
     régions de Madagascar et ses voisins ; `laicite-republique` (3e) → les symboles et institutions de la République
     de Madagascar ; `moyen-age` (5e) → peuplement de Madagascar et premiers royaumes ; `republique-xixe` (4e) → le
     royaume de Madagascar au XIXe siècle ; `etat-moderne` (2de) → royaumes et empires d'Afrique ; `troisieme-republique`
     (1re) → la colonisation de Madagascar (1896-1960) ; `industrialisation-france` (1re) → l'économie de Madagascar ;
     `cinquieme-republique` (Tle) → les Républiques de Madagascar depuis 1960 ; `construction-europeenne` (Tle) →
     Union africaine, SADC, Commission de l'océan Indien.
   - **Adapter** (exemples malgaches) : `habiter-metropole` (Antananarivo), `metropolisation`.
   - **Ajouter** : relief, climat et fleuves de Madagascar ; faune et flore endémiques ; l'Afrique (pays, fleuves,
     déserts) ; l'océan Indien et ses îles ; 1947 et l'indépendance de 1960 ; cartes de Madagascar (contours Natural
     Earth déjà dans l'app).
   - **Garder** (déjà mondiales) : continents et océans, grandes périodes, guerres mondiales, urbanisation, mondialisation,
     mers et océans, Renaissance, ouverture atlantique, régimes totalitaires, monde bipolaire.

1. ✅ Publié en 1.2.1 le 2026-11-29. ✅ 1.2.2 publiée le 2026-11-30 (build 2038, avec l'accord d'Antsa) : interfaces
   par âge, carte de progression, révision graduée, accords et deux mains, clavier réparé sur petit écran ; le site
   et le flux de mise à jour annoncent 1.2.2 (somme de contrôle vérifiée).
2. ⏳ **Piano, entraînement** (comme la partie contre le robot aux échecs) :
   - « Mes partitions » : chansons du domaine public en plusieurs niveaux (main droite → deux mains → accords),
     portée qui défile, l'app attend la bonne note, puis jeu en mesure avec métronome, étoiles ;
   - « Improviser » : boucle d'accompagnement (do – fa – sol – do, puis blues, grilles mineures), notes conseillées
     colorées, l'app rejoue l'improvisation ;
   - défi du jour piano (lecture, rythme, accords, oreille mêlés).
3. 🔄 **Piano, suite des cours** (plan dans `docs/piano.md`). ✅ 2026-11-30 (ADR 0091) : accords (quinte, do-fa-sol,
   majeur et mineur) et deux mains (chacune son tour, ensemble) sur deux portées ; vérifié sur l'émulateur, ⏳ tablettes.
   ✅ Corrigé au passage : le bas d'une activité réduite ne répondait plus (clavier du piano au format SM-X135G) ;
   noms de l'accueil sur deux lignes.
   ✅ 2026-11-30 (ADR 0092) : passage du pouce, gammes de do (deux mains), sol et ré majeur, doigté écrit au-dessus des
   notes ; vérifié sur l'émulateur (gammes jouées jusqu'à l'étoile), **publié en 1.2.3** (build 2039), ⏳ tablettes.
   ✅ 2026-11-30 (ADR 0093) : bémols sur la portée et à la voix (« si bémol », « fa dièse »), gammes de fa et si♭,
   arpèges (do, fa, sol, la mineur) ; vérifié sur l'émulateur, **publié en 1.2.4** (build 2040, 2026-12-01), ⏳ tablettes. Reste : 
   (liaisons et triolets faits, ADR 0114-0115) ; oreille (intervalles, dictée écrite ; rejouer à l'oreille fait) ; accords (septièmes
   autres que sol 7) ; arpèges sur deux octaves ; gamme mineure mélodique ;
   deux mains (quintes et basse d'Alberti faites) ; (nuances, staccato, legato faits, ADR 0116-0118) ; niveau au-dessus (esprit Czerny
   op. 599, Petit livre d'Anna Magdalena, Burgmüller op. 100).
   ✅ 2026-12-01 (ADR 0094) : gammes mineures (la mineur deux mains, mi et ré mineur harmoniques) ; ♯ qui disparaissait sous la clé
   en paysage corrigé ; vérifié sur l'émulateur, **publié en 1.2.5** (build 2041, 2026-12-06), ⏳ tablettes.
   ✅ 2026-12-01 (ADR 0095) : arpèges main gauche (5 4 2 1), renversements, accord de sol 7 vers do ; secondes d'un
   accord qui se recouvraient corrigées ; vérifié sur l'émulateur, **publié en 1.2.5** (build 2041, 2026-12-06), ⏳ tablettes.
   ✅ 2026-12-02 (ADR 0096) : rejouer à l'oreille (nouveau mode, notes cachées, départ sur do) ; basse d'Alberti main
   gauche (do-sol-mi-sol, fa, sol) ; vérifié sur l'émulateur, **publié en 1.2.5** (build 2041, 2026-12-06), ⏳ tablettes.
   ✅ 2026-12-04 (ADR 0097) : silences (soupir, demi-pause) dans les rythmes ; quintes main gauche sous la mélodie ;
   noms qui se touchaient sous la partition corrigés ; vérifié sur l'émulateur, **publié en 1.2.5** (build 2041, 2026-12-06), ⏳ tablettes.
  ✅ 2026-12-06 (ADR 0098) : mesures (chiffrage 2/4, 3/4, 4/4 et barres de mesure) dans les rythmes ; vérifié sur
  l'émulateur, **publié en 1.2.6** (build 2042, 2026-12-06), ⏳ tablettes.
  ✅ 2026-12-08 (ADR 0108) : pause et demi-soupir (leçon CE1 après les croches) ; débordement des cartes de l'accueil
  au format SM-X135G corrigé ; vérifié sur l'émulateur, publié en 1.3.0 le 2026-12-08, ⏳ tablettes.
  ✅ 2026-12-08 (ADR 0109) : lire sur deux portées, lire des notes à la suite (mode `lecture`) ; texte du sol en clé
  de fa corrigé ; vérifié sur l'émulateur, publié en 1.3.0 le 2026-12-08, ⏳ tablettes.
  ✅ 2026-12-09 (ADR 0110) : lire vite, contre la montre (chrono et record par enfant, sans punition) ; vérifié sur
  l'émulateur, publié en 1.3.1 le 2026-12-09, ⏳ tablettes.
  ✅ 2026-12-09 (ADR 0111) : la pause qui remplit une mesure (« | s4 | », 2/4, 3/4, 4/4) ; vérifié sur l'émulateur,
  publié en 1.3.1 le 2026-12-09, ⏳ tablettes.
  ✅ 2026-12-09 (ADR 0113) : la noire pointée et la croche (« 1.5 0.5 », point dessiné) ; vérifié sur l'émulateur,
  publié en 1.3.2 le 2026-12-10, ⏳ tablettes.
  ✅ 2026-12-09 (ADR 0114) : les triolets (« t », « 3 » au-dessus, « tri-o-let ») ; vérifié sur l'émulateur,
  publié en 1.3.2 le 2026-12-10, ⏳ tablettes.
  ✅ 2026-12-09 (ADR 0115) : les liaisons (« 2~ », arc même par-dessus la barre, note liée non frappée) ; vérifié sur
  l'émulateur, publié en 1.3.2 le 2026-12-10, ⏳ tablettes.
  ✅ 2026-12-10 (ADR 0116) : les nuances à l'oreille (p, f, crescendo, decrescendo ; le moteur joue doux ou fort ;
  le signe s'écrit sous la portée une fois trouvé), leçons `nuances-piano-forte` (CP) et `nuances-crescendo` (CE1) ;
  vérifié sur l'émulateur, publié en 1.3.3 le 2026-12-10, ⏳ tablettes (la différence s'entend-elle au haut-parleur ?).
  ✅ 2026-12-10 (ADR 0117) : le staccato (« mi4. », point du côté opposé à la hampe ; la note compte au relâcher,
  < 250 ms piquée, ≥ 400 ms tenue ; la touche relâchée s'éteint) ; vérifié sur l'émulateur, publié en 1.3.3 le 2026-12-10,
  ⏳ tablettes, seuils à régler avec un enfant ; au vrai piano (micro), la durée n'est pas encore vérifiée.
  ✅ 2026-12-10 (ADR 0118) : le legato (« (do4 ré4 mi4) », arc du côté des têtes ; sous la liaison, la note suivante
  avant de lâcher la précédente, 80 ms de marge ; juge du toucher commun avec le staccato) ; vérifié sur l'émulateur à
  deux doigts, publié en 1.3.3 le 2026-12-10, ⏳ tablettes, marge à régler avec un enfant.
4. ⏳ **Approches par âge** pour échecs, code et dessin (≤ 7, 8–11, 12+ : jeu et voix / défis courts / théorie).
5. ✅ **Carte de progression** (ADR 0089) : « Ma carte » dans chaque domaine, chemin classe par classe, « Tu es ici »,
   classe suivante en pointillé ; toucher une étape lance la leçon. Vérifié sur l'émulateur.
6. ✅ **Révision espacée plus intelligente** (ADR 0088) : du premier coup → boîte suivante ; après plusieurs essais →
   même boîte ; oubli → deux boîtes en arrière ; 6e boîte à 32 jours. « À revoir » existait déjà sur l'accueil.
7. ✅ **Bilan hebdomadaire parents** : déjà en place (ADR 0061, 0071) — jours joués, minutes, notions acquises, à aider
   avec l'explication, progrès sur la semaine d'avant, un conseil.
8. ⏳ Relecture de l'ordre du piano par un professeur ; essai avec des enfants.

## 🔄 2026-11-21 — Alerte Play Protect sur une tablette (signalée par Antsa)

- ✅ Cause trouvée : les APK étaient signés avec la clé debug Android (`CN=Android Debug`). Permissions saines.
- ✅ Clé propre à l'app + rotation v3 (ADR 0080) dans `tool/release.sh` ; clés copiées sur le NAS. Vérifié sur l'émulateur :
  la mise à jour s'installe par-dessus la 1.1.9 sans désinstaller, progression gardée.
- ✅ 1.2.0 publiée le 2026-11-21 (build 2036), signée avec la nouvelle clé ; installée par-dessus sur l'émulateur, progression gardée.
- ⏳ Sur la tablette, après la mise à jour : relancer l'analyse Play Protect. Si l'alerte reste, « Envoyer pour analyse »
  ou recours développeur : https://support.google.com/googleplay/android-developer/contact/protectappeals

## 🔄 Après la 1.0.9 (2026-11-11) — publié en 1.3.5

- ✅ 2026-11-13 : fenêtre de classe −2/+2 (ADR 0070), vérifiée sur l'émulateur en 6e (CM1 à 4e). Petit émulateur au format de
  la SM-X135G (`tool/emulateur.sh`, consigne d'Antsa). 38 leçons de plus : français 6e/2de/1re et philosophie de Terminale (7),
  anglais 6e→2de (7), logique et tableaux CE2→6e (6), maths (6), sciences (6) et histoire-géographie (6) du lycée.
  Vidéos : les rangées de matière ne répètent plus « Pour toi » en tête. Quiz : la question, plate et cernée, ne ressemble
  plus à une réponse. Vidéo de démonstration de 2 min (émulateur, narration Piper « siwis » CC BY 4.0, musique originale) :
  `demo/zanakiantsa-demo-2min.mp4`, hors git.
- ⏳ Sur l'émulateur : la voix française de Google ne marche pas (voix intégrée absente) et l'émulateur s'arrête en quittant la
  3D (rendu logiciel). La tablette reste la référence : écoute et 3D à refaire dessus.

- ✅ 34 leçons ajoutées (tests et analyse verts) : code CP→CM2 (6, lire un programme avant d'en écrire), sciences 5e→3e (8),
  histoire-géographie 6e→3e dont la laïcité en EMC (8), échecs 4e→Terminale (6 finales, positions vérifiées par calcul
  complet), musique CP→CM2 (6 ; « Les sons » va jusqu'au CM2, 1 h d'arts sur 2 dans la journée du CM). La voix dit « fois »
  pour « * » des programmes. ⏳ Essai sur la SM-X135G (non branchée le 2026-11-11) : réponses longues, « Ω », « forte ».
- ⏳ Vidéo de démonstration d'une minute : l'enregistrement du 2026-11-08 est perdu (/tmp effacé) ; à refaire sur une tablette.
- ⏳ Programme d'histoire-géographie du BO n° 22 du 28 mai 2026 et futur programme d'arts : à relire dès que lisibles.

## Après la 1.0.6 (2026-11-08)

- ✅ Niveaux (ADR 0069) : carnet sans les leçons sous le plancher ; journée selon les horaires officiels de la classe à
  partir du CM1 ; code et échecs depuis le début (cours avant toute question) ; énoncés de code bien affichés. Essayé à 12 ans.
- ✅ Vidéos (ADR 0068) : plein écran, liste blanche stricte dans le lecteur, pas de limite de durée, pas d'IA, filtre par
  vidéo, masquage par un parent, 119 chaînes (`docs/videos-chaines.md`), découverte chaque lundi (ticket GitHub).
- ⏳ Plein écran en tournant la tablette à la main ; bouton « Masquer » pas essayé sur la tablette.
- ⏳ Trous de vidéos : informatique et échecs 5-7 ans, dessin et logique en français ; Des chiffres et des lettres (officielle ?).
- ⏳ Avis d'un enseignant sur les poids de la journée.
- ✅ 21 leçons ajoutées (explorer GS/CE1/Terminale, sciences GS→Terminale, français CP, code CE1) ; bug « Attempt used after
  disposed » corrigé. 🔄 Parcours de toutes les leçons sur la tablette (build d'essai DEV_SKILL installé : remettre la 1.0.8).
- ✅ Parcours des 352 leçons sur la tablette : rien de coupé pendant l'exemple, réponse montrée ramenée sous les yeux, flèche
  « la suite plus bas », mots entiers sous les images, « ? » jamais seul, séance gardée abandonnée après un changement d'âge,
  bulle de Robi lisible en paysage. Mémoire en version publiée : ≈ 196 Mo.
- ✅ Vidéos rangées par matière (rangées qui défilent, « Tout voir ») ; 134 chaînes dont Fabrizio Bucella, Julien Bobroff,
  La Physique Autrement, CNRS, Palais de la découverte ; Alloprof sans les vidéos pour enseignants.
- ❓ PhiloSophia : chaîne YouTube introuvable (lien à demander à Antsa). Écartées : StarTalk, Micode, Scilabus (sponsors,
  sujets adultes, shorts). ⏳ Vérifier que les chaînes anglaises ne passent pas en doublage automatique (lecteur en anglais).

## ✅ Français / anglais (ADR 0064)

- ✅ Interrupteur dans l'espace parent : toute l'app, leçons comprises ; 10 domaines sur 10 traduits. Essayé sur la SM-X135G
  avec `tool/ecoute.py` : la voix suit la langue (en-GB / fr-FR), les mots étudiés gardent leur langue (« no » en fr-FR).

## ⭐ Priorité suivante (demande d'Antsa, 2026-11-07)

- ✅ **Contenu pour tous les niveaux** (publié en 1.0.1, 2026-11-08) : ≈ 150 leçons du CE2 au lycée (maths, français,
  anglais, sciences, histoire-géographie, code, échecs) et 38 livres, dont 27 classiques du domaine public.
  ⏳ Relecture par un enseignant et par un anglophone.

## 0. Erreurs signalées

- ✅ 2026-11-08 : ≈ 60 leçons de plus en français et en anglais (maths CM2–3e, français CM2–3e, anglais CP–CE1 et lycée dont
  famille et émotions, sciences et histoire-géographie 2de–1re, NSI 1re–Terminale, échecs collège avec le thème « déviation »
  vérifié par le moteur). Code des quiz affiché en bloc à chasse fixe ; chimie et unités dites en mots (ADR 0067).
  ⏳ Relecture enseignant et anglophone ; faits « supposés » listés par les rédacteurs (dates d'histoire, 15 °C).

- ✅ Fait (2026-11-08, demande d'Antsa) : mondes adaptés à l'âge — petits, 8–11 ans, 12 ans et plus (ADR 0066).

- ✅ Corrigé (2026-11-08, signalé par Antsa) : à 12 ans, « compter 4 voitures » (diagnostic d'une notion de CM1). Plancher de
  classe, choix de la leçon dans Explorer (ADR 0065), protégé par `test/floor_test.dart`.

- ✅ Corrigé (2026-11-07, SM-X135G en paysage, texte système à 150 %) : le clavier laisse ~200 dp et la fenêtre du calcul parent
  cachait la question et le champ. Fenêtre compacte ; protégé par `test/parent_gate_test.dart` (paysage, densité 1,75, texte × 1,5).
- ✅ Corrigé (même jour, signalé par Antsa) : en paysage, la fin de la bulle de Robi était cachée (zone qui défilait sans le
  montrer) et « Mes livres » tombait à moins de la moitié de sa taille ; la présentation d'un domaine passait sous « C'est parti ! » ;
  « Explore everything » se coupait. Essayé sur la tablette. ⏳ Reste : un test d'accueil en paysage (l'accueil demande l'état complet de l'app).

- ✅ Corrigé (trouvé le 2026-11-07, versions 0.9.0 et 0.10.0) : au format SM-X135G, la bonne réponse au calcul n'ouvrait plus l'espace
  parent : le clavier réorganise l'accueil, le bouton disparaît, `context.mounted` devenait faux. Donc plus de mise à jour depuis
  l'app sur ces écrans : passer par le site. Protégé par `test/parent_gate_test.dart`. Publié en 0.11.0 ; les appareils bloqués s'installent depuis le site.

## Étape 0 — Cadrage ✅

- ✅ `CLAUDE.md`, `docs/vision.md`, dépôt public `raantss18/zanakiantsa`
- ✅ ADR 0001 dépôt et licences · 0002 voix · 0003 méthode du spike · 0004 tablettes de test

## Étape 1 — Teardown ✅

- ✅ `docs/teardown.md` : 11 applis, matrice, 16 pistes de différenciation

## Étape 2 — Pédagogie ✅

- ✅ `docs/pedagogie.md` : règles sourcées + checklist de revue d'activité
- ✅ Décisions d'Antsa : ADR 0005 langue · 0006 trois essais · 0007 maîtrise 4/5 + Leitner · 0008 retour positif ·
  0009 ML Kit

## Étape 3 — Choix techniques ✅

- ✅ Spike Flutter / Compose / Godot mesuré sur les deux SM-X135G (`spikes/RESULTATS.md`)
- ✅ ADR 0010 : Flutter + Flame
- ✅ ADR 0011 : mises à jour faites par l'app elle-même
- ✅ `docs/architecture.md`
- ✅ `docs/licences.md`
- ✅ `docs/conformite.md` (YouTube III.E.1, CNIL, loi malgache 2014-038, Google Play, ML Kit, TTS)
- ⏳ `docs/confidentialite.md` : seulement si l'app sort un jour de la famille (obligatoire sur Google Play)
- ⏳ Vérifier les permissions ajoutées par les plugins `google_mlkit_*` au manifeste (au moment de les intégrer)
- ✅ ADR 0012 : ML Kit accepté (usage familial) malgré sa licence non open source
- ✅ Restriction « sources inconnues » absente du profil supervisé (vérifié par `dumpsys`, deux tablettes)
- ⏳ Mise à jour réelle de bout en bout sous Family Link (étape 4, tâche 10)

## Étape 4 — Tranche verticale « Compter & calculer » (5–7 ans) 🔄

1. ✅ Squelette Flutter (`app/`) : thème, navigation (← retour ≠ Accueil), espace parent derrière une multiplication
2. ✅ `core/` : maîtrise 4/5, Leitner, 3 essais selon l'âge, journal, rapport — 12 tests unitaires
3. ✅ Contenu YAML (7 compétences sourcées sur les programmes officiels) + `tool/build_content.dart` (validation,
   graphe, `docs/voix/script.csv`, 51 phrases)
4. ✅ Accueil à voix off + fil rouge (pierre étoilée par séance finie, testé sur tablette)
5. ✅ Activité 1 : dénombrer (Flame) — testée sur tablette, y compris la démonstration après 3 erreurs (5 ans)
6. ✅ Activité 2 : composer (jetons carrés = déjà là, ronds = ajoutés) — testée sur tablette
7. ✅ Activité 3 : calcul, chiffres tracés au doigt reconnus par ML Kit (3 sur 3 sur tablette) ; trois choix sans modèle
8. ✅ Aide qui monte (indice → exemple → démonstration/indice) + retour descriptif + encouragement
9. ✅ Rapport des 7 derniers jours (espace parent), testé sur tablette
10. 🔄 Mise à jour depuis l'app : chaîne de signature vérifiée (`tool/release.sh` → test Dart) ; **pas encore testée de
    bout en bout** (première publication GitHub à faire par Antsa, `docs/RELEASING.md`)
11. ✅ CI GitHub Actions : contenu à jour, analyse, tests, APK < 60 Mo (`.github/workflows/app.yml`) — pas encore
    exécutée sur GitHub
12. ✅ Mesures (2026-11-02) : APK arm64 26,4 Mo ; démarrage à froid 471 / 473 ms ; mémoire 108–119 Mo à l'accueil,
    119–133 Mo en séance (tablettes A / B)
13. ✅ Écrans adaptatifs portrait/paysage (ADR 0013), testés sur la tablette B en paysage
14. ⏳ Activité 3 en paysage et composer en paysage : vérifier sur tablette (seul dénombrer l'a été)
15. ⏳ Voix enregistrées avant l'essai enfants (ADR 0002) — script : `docs/voix/script.csv`
16. ⏳ Essai avec 3–5 enfants (accord parental) → `docs/essai-01.md`
17. ⏳ Objets plus grands en paysage ; durée réelle d'une séance de 8 questions à mesurer

## Étape 4 bis — Univers visuels et contenu enrichi ✅ (2026-11-03)

- ✅ Design system `docs/design.md` (skill design-system), contrastes AA vérifiés par `app/tool/contrast.py`
- ✅ 6 univers selon le genre (ADR 0014) : robots, voitures, espace / fées, poupées & mode, princesses ; Twemoji + Andika
- ✅ Énoncé écrit + dit dans un bandeau narrateur à hauteur fixe (ADR 0016) ; consignes raccourcies (≤ 60 car.)
- ✅ Récompenses : étoiles, autocollants, album (ADR 0015), célébration aux objets de l'univers
- ✅ Phrases accordées à l'univers : genre (un/une, chacun/chacune), élision (d'engrenages), singulier pour 0 et 1
- ✅ Défauts corrigés et protégés par tests : grille de placement à 9 cases pour 10 objets, chevauchement possible
  d'objets voisins, « 1 couronnes », chemin du fil rouge peu visible, bouton inactif invisible sur fond de nuit
- ✅ Vérifié sur tablette : 6 univers (accueil + 1re question), choix du monde, album, composer (A portrait, B
  paysage), calcul avec démonstration ; 25 tests ; APK 27,9 Mo ; démarrage 0,48–0,66 s ; mémoire 125–145 Mo
- ✅ Calcul aux couleurs du monde : objets du monde sous les nombres, énoncé-histoire avec la mascotte (« Robi a 1
  engrenage. Il en arrive 5. Combien en tout ? »), résultat trouvé affiché dans la case ; a et b ≥ 1 dans les histoires
- ✅ Scène de réussite propre à chaque monde, vérifiée en capture sur les 6 mondes (2026-11-03)
- ✅ Fil d'histoire (8 épisodes par monde, un par séance finie) et bruitages par monde synthétisés par code (ADR 0017) ;
  vérifié sur tablette A (robots) : épisode en fin de séance et à l'accueil, son joué (lecteur à 22 050 Hz relevé) ; 27 tests
- ✅ Vérifié sur l'émulateur `zanakiantsa_tab` (Android 16, 800 × 1340) : monde des fées, épisodes 1 à 3, sons joués,
  fin de séance et accueil en paysage (densité de la tablette B)
- ✅ Version 0.2.0 publiée (2026-11-03, `app-v0.2.0`, build 2002) ; sur l'émulateur, la 0.1.0 trouve, télécharge et
  vérifie la 0.2.0 puis ouvre l'installateur Android ; la dernière étape (autoriser « sources inconnues ») reste à
  faire par Antsa, réglage de sécurité
- ✅ Mesuré sur la SM-X135G (1.0.2, 2026-11-08) : démarrage à froid 0,63–0,66 s (`am start -W`, 3 essais) ; mémoire
  (PSS) 145–158 Mo à l'accueil, 179 Mo en séance, 231 Mo dans la liseuse, plafond ≈ 340 Mo après bibliothèque et
  partie contre Maia (mémoire graphique du moteur de rendu, 30 → 185 Mo ; stable, pas de fuite) ; défilement de la
  bibliothèque à 90 Hz : 278 images sur 279 en 10–11 ms, 0 perdue (`dumpsys SurfaceFlinger --timestats`).
  ⏳ Mémoire graphique : vider le cache d'images en quittant la bibliothèque n'a rien changé ; piste suivante : couvertures
  décodées plus petites, ou réglage du moteur de rendu.
- ⏳ Voix enregistrées : les phrases dépendent maintenant de l'univers et des nombres → la synthèse vocale reste
  nécessaire pour elles ; à décider (ADR 0002)
- ⏳ Essai avec les enfants : observer l'effet des autocollants sur l'intérêt pour l'activité (ADR 0015)

## Étape 4 ter — Journée en 3 activités et nouveaux domaines 🔄 (2026-11-03)

- ✅ Journée de 3 activités qui alternent (nombres / vivant / dessin, puis suites / sons / échecs), temps réglé par
  le parent (90 min par défaut), pause entre deux, « À demain » (ADR 0018)
- ✅ Nouveaux domaines (ADR 0019) sourcés sur le programme de maternelle consolidé 2026 et les règles FIDE :
  vivant (4 compétences, 21 questions), suites (4), sons (4), dessin (8 sujets, « Mes dessins »), échecs (5 pièces)
- ✅ Vérifié sur l'émulateur : accueil portrait et paysage, vivant (bonne/mauvaise réponse), dessin jusqu'à
  l'album, suites, sons (lecture des deux sons), échecs (coup interdit → points) ; 38 tests
- ⏳ Pas vérifié : passage de la pause et de « journée finie » en conditions réelles (il faut 30 min par activité ;
  couvert par les tests unitaires du temps compté), cavalier et dame jusqu'au bout, sons en paysage
- ⏳ Voix enregistrées pour les nouvelles phrases (`docs/voix/script.csv`)

## Priorités demandées par Antsa (2026-11-03) ✅ première tranche de chacune

1. ✅ **Cours d'échecs** (ADR 0020) : 13 leçons, des déplacements au mat en un coup ; ⏳ parties contre l'app, roque,
   promotion
2. ✅ **Bâtonnets, multiplication, partage** (ADR 0021) : 12 compétences CP–CE2, dont soustraire en cassant une
   dizaine, faire des paquets (combien de parts ?), tables de 6 à 9 (2026-11-03) ; ✅ addition et soustraction posées, chiffre par chiffre (ADR 0046)
3. ✅ **Anglais** (ADR 0022) : couleurs, nombres, animaux, corps ; ✅ CE2 → 3e calés sur les programmes publiés (BO 2025
   et 2026, copies lues : URL officielles à substituer) ; ⏳ voix anglaise hors ligne sur la tablette
4. ✅ **Exploration 3D sur GPU** (ADR 0024) : système solaire et corps ; ⏳ organes, fluidité sur vraie tablette
5. ✅ **Programmer un robot par blocs** (ADR 0023) ; ✅ boucles, conditions, variables, Python (leçons 6e → 2de) ; ✅ programmes libres type Scratch : le robot dessine et joue des notes, programmes enregistrés (ADR 0076)
6. ✅ **Solides en 3D** (ADR 0024) ; ⏳ manipulation libre type GeoGebra
- ✅ 3e journée : anglais / code / explorer (les journées tournent sur 3 jours, ADR 0018)
- ✅ Vérifié sur l'émulateur : mat en un coup, bâtonnets (lire, construire), paquets, partage, tables, solide 3D,
  planètes, corps, robot (programme faux puis juste), anglais (voix en-GB utilisée) ; 47 tests
- ✅ Version 0.3.0 publiée (2026-11-03, build 2003) ; montée 0.2.0 → 0.3.0 vérifiée sur l'émulateur (base v1 → v2,
  réglages conservés)
- ✅ Corrigé : une voix de synthèse muette bloquait la séance (attente sans fin de la fin de phrase) → chaque attente
  de voix est bornée (`speechBudget`)
- ✅ Interrupteurs voix / musique dans chaque leçon, trame sonore douce par monde (ADR 0025)
- ✅ Bibliothèque hors ligne (ADR 0026) : 55 livres African Storybook (CC BY 4.0), 6 étagères dont « Curiosité » et
  « Pour les grands » (niveaux 4–5), liseuse avec « Lis-moi », marque-page par livre, « Mon livre en cours »
- ✅ Corrigé (signalé par Antsa sur téléphone) : noms des cartes du jour coupés (« Les n… ») → carte compacte sous
  440 dp ; rangée du bas, carte « livre en cours » et choix d'images revus ; vérifié au format téléphone
  (1080 × 2400, densité 440, police 115 %)
- ✅ Version 0.4.0 publiée (2026-11-03, build 2004)
- ✅ Identité visuelle « autocollant » : logo-texte, icône adaptative et monochrome, écran de démarrage, titres
  (ADR 0027) ; ressources : pause du son en arrière-plan, polices réduites, caches bornés (ADR 0028)
- ✅ Retours d'Antsa du 2026-11-03 : calcul qui se répète → tirage sans répétition et énoncés variés (ADR 0030) ;
  « Lire et écrire » (ADR 0031) ; questions de sciences trop redondantes → 55 questions et 2 compétences de plus
  (milieux de vie, besoins) ; « Tout explorer » (ADR 0032) ; animation de méthode par domaine (ADR 0033) ; profils
  enfants et point de départ selon l'âge (ADR 0034) ; contenu CE1 (ADR 0035)
- ✅ Suites de nombres (de 1, 2, 10 en 10 ; à rebours ; bande jusqu'à 1000) et états de l'eau (CP, CE1), ADR 0036
- ✅ Version 0.6.0 publiée (2026-11-03, build 2006) ; montée 0.5.0 → 0.6.0 vérifiée sur l'émulateur (réglages repris
  dans le profil « Enfant 1 »)
- ✅ Sens du tracé des lettres attachées (ADR 0049) ; ⏳ plus de contenu CE1-CE2 (sons, anglais, problèmes)
- ✅ Version 0.5.0 publiée (2026-11-03, build 2005) ; montée 0.4.0 → 0.5.0 vérifiée sur l'émulateur
- ✅ Pédagogie inspirée de Brilliant (ADR 0029) : découverte guidée (idée + exemple résolu) à la première rencontre
  de 51 compétences ; erreurs expliquées (nombres, échecs, robot) ; erreurs typiques proposées en priorité
- ✅ Test de départ par domaine (ADR 0045) ; ✅ explications pour les réponses en images (ADR 0048)
- ✅ APK 39,9 Mo en 1.0.2 avec 93 livres (budget 60 Mo) : au-delà, proposer des livres en téléchargement depuis l'app
- ✅ Contenu de cycle 3 pour les plus grands : fractions (ADR 0056), décimaux, multiplication et division posées, grands nombres, français, histoire-géographie, sciences (1.0.1)
- ⏳ Voix enregistrées pour toutes les nouvelles phrases ; essai avec l'enfant

## Avant la version 0.7.0 — retours d'Antsa sur téléphone (2026-11-03), par ordre de priorité

Aucune publication tant que toute cette liste n'est pas faite et vérifiée sur l'émulateur (tablette et téléphone).

1. ✅ **Blocage** : exercice d'écoute figé, voix coupée — tout appel au son est borné et ses erreurs rattrapées ;
   l'état « occupé » est toujours libéré (`test/sound_bounded_test.dart`).
2. ✅ **Voix** : le français dit avec l'accent anglais après l'anglais — un seul moteur de synthèse, langue réglée
   avant chaque phrase (ADR 0037). ⏳ à confirmer à l'oreille sur le téléphone.
3. ✅ **Reprendre où l'enfant s'est arrêté** (ADR 0039) : sortir d'un domaine en cours de séance puis y revenir reprend à la même
   question (même plan, mêmes étoiles), sans recommencer au début.
4. ✅ **Ennui** : séance entrelacée (une question sur trois sur ce qui est acquis), compétence acquise = on passe à la
   suivante (ADR 0037) ; corps humain posé par l'usage et les vêtements.
5. ✅ **Consignes** : toutes réécrites — quoi faire, comment répondre, quand c'est réussi (ADR 0037).
6. ✅ **Dessin** : sujets précis avec critères ; vérifié (traits, taille, puis modèle de dessins sur l'appareil) ;
   pas reconnu → « On dirait plutôt… » et ce qu'il manque ; plus de « Bravo » pour un gribouillis (ADR 0038).
7. ✅ **Fin de série** : « Continuer » (flèche vers l'avant, « nouvelles questions ») au lieu de « Encore » ↻.
8. ✅ **Bandeau « Nouveau »** qui débordait sur téléphone.
9. ✅ **Échecs** : ✅ jouer contre le robot (niveaux) ou à deux ; ✅ parties enregistrées ; ✅ analyse des parties (pièce
   laissée en prise, mat manqué, prise gratuite manquée), ADR 0040 ; ✅ leçons avancées : roque, promotion, prise en passant,
   fourchette, pièce non protégée, mat du couloir (règles : FIDE ; tactiques : positions vérifiées par le moteur, `test/problems_test.dart`). Corrigé au passage :
   les pièces noires autres que roi et pion étaient invisibles (images manquantes).
10. ✅ **Programmation type Scratch** : blocs emboîtés « répéter n fois », « répéter jusqu'à l'objet », « si rocher
    devant » (ADR 0041) ; ✅ variable : un compteur, essayé sur trois parcours (ADR 0050, CM2).
11. ✅ Même profondeur pour chaque domaine (ADR 0042) : accueil de domaine (apprendre, défi avec record, mon
    carnet), erreurs gardées au journal et montrées à l'enfant et au parent, anglais CE1. ⏳ Sons au-delà de la GS :
    source à trouver.
12. ✅ **Son** (retour du 2026-11-03 au soir) : la voix ne continue plus après avoir quitté un écran ni en
    arrière-plan ; une erreur du moteur ne laisse plus de longs silences ; « La voix » dans l'espace parent (moteur,
    essai, conseil) — ADR 0043. ⏳ À confirmer à l'oreille sur le téléphone.
13. ✅ Version 0.7.0 publiée (2026-11-03, build 2007) ; montée 0.6.0 → 0.7.0 vérifiée sur l'émulateur (réglages,
    temps joué et réponses repris, base v4), publiée avec l'accord d'Antsa.

- ✅ **Site vitrine** (ADR 0055) : https://raantss18.github.io/zanakiantsa/ — téléchargement de la dernière version, nouvelles
  (versions et notes de lecture), flux Atom ; reconstruit à chaque version publiée ; sommaire et nombre de compétences lus dans la version publiée. ⚠ Déclencheur « version publiée » : a échoué à la 0.11.0 (Pages n'accepte que `main`), corrigé ensuite ; le correctif ne s'appliquera qu'à partir de la prochaine version, à vérifier là (`tool/publish.sh`). Filet : reconstruction quotidienne. ⏳ Lecteurs d'écran, Safari, Firefox ;
  ⏳ une page « Nouvelles » dédiée et d'autres notes de lecture quand il y en aura .

## Version 0.10.0 (2026-11-07) : publiée

- ✅ Préparée : `0.10.0+10`, APK signé `release-out/zanakiantsa-0.10.0-arm64-v8a.apk` (build 2010, 35,8 Mo), signature de
  `release.json` vérifiée par `release_out_test`. Contenu : analyse fine des parties avec Stockfish 11 (ADR 0053),
  activités agrandies et texte à côté en paysage, pages de listes centrées (ADR 0054).
- ✅ Vérifié sur l'émulateur : montée 0.9.0 → 0.10.0 (partie enregistrée conservée, analyse affinée par Stockfish à
  l'ouverture, moteur arrêté ensuite). ✅ Vue sur la SM-X135G : partie de 2 coups analysée en ≈ 3 s ; ⏳ durée de l'analyse sur du
  vrai matériel.
- ✅ Publiée avec l'accord d'Antsa : https://github.com/raantss18/zanakiantsa/releases/tag/app-v0.10.0 ; `latest/release.json` annonce 0.10.0 (build 2010) et le fichier téléchargé a la même somme de contrôle que l'APK vérifié.

## Version 0.9.0 (2026-11-05) : publiée

- ✅ Préparée : `0.9.0+9`, APK signé `release-out/zanakiantsa-0.9.0-arm64-v8a.apk` (build 2009, 35,4 Mo), signature de
  `release.json` vérifiée par `release_out_test`. Contenu : Maia (ADR 0051), compteur (ADR 0050), mise en page
  adaptative (ADR 0052), images expliquées (ADR 0048), sens du tracé (ADR 0049), opérations posées (ADR 0046).
- ✅ Vérifié sur l'émulateur : montée 0.8.0 → 0.9.0 (trois parties enregistrées conservées) ; Maia dans l'APK signé
  (le moteur se lance, répond 1…e5). ✅ Vu sur la SM-X135G : Maia 1900 joue son 1er coup ≈ 3 s après l'ouverture (chargement compris), puis répond en 1–2 s.
- ✅ Publiée avec l'accord d'Antsa : https://github.com/raantss18/zanakiantsa/releases/tag/app-v0.9.0 ;
  `latest/release.json` annonce 0.9.0 (build 2009) et le fichier téléchargé a la même somme de contrôle que l'APK vérifié.

- ✅ **Mise en page adaptative** (ADR 0052), retour d'Antsa : sur une tablette, l'accueil cachait les trois thèmes, la
  police était trop grande et l'échiquier trop petit en paysage. L'accueil passe en deux colonnes en paysage et défile
  au lieu d'écraser les cartes ; la partie, la revue et les leçons d'échecs ont un grand échiquier avec le texte à
  côté ; la police système est plafonnée à 130 % (115 % sur écran bas). ⏳ À confirmer sur la vraie tablette ;
  ⏳ les autres écrans (comptage, lecture, dessin…) n'ont pas encore de version paysage.

- ✅ **Activités agrandies sur grande tablette** (ADR 0054) : en paysage, le texte passe à gauche et l'activité remplit la
  place (jusqu'à 1,6 fois plus grande) ; sous 460 × 520 dp rien ne change. Vérifié sur l'émulateur au format Xiaomi Pad 7,
  les 25 compétences. Accueil de domaine, carnet, espace parent et liste des parties en colonne de 760 dp ; album, bibliothèque, liseuse déjà bons. ⏳ Vraie tablette ; ⏳ test de départ et fin de séance en paysage.

## Avant la version 0.8.0 (2026-11-05), par ordre de priorité

1. ✅ **Voix** : sur un autre appareil (réglé en anglais), le français était lu en anglais. Cause : le moteur Android
   revient à la langue du téléphone quand il redémarre, et l'app croyait le français toujours réglé. Langue réglée
   et vérifiée avant chaque phrase, plus aucune mémoire ; sans voix française, on se tait (ADR 0044,
   `test/voice_language_test.dart`). Vérifié sur l'émulateur en en-US. ⏳ à l'oreille sur l'appareil en question.
2. ✅ **Test de départ par domaine** (ADR 0045) : « Je sais déjà » dans l'accueil de chaque domaine. Au plus 6
   compétences, 2 questions chacune ; il s'arrête à la première hésitation. Les compétences sues au test redeviennent
   à apprendre si l'enfant les rate ensuite. Vérifié sur l'émulateur (nombres, suites). ⏳ Pas vu sur un profil
   neuf : l'exemple guidé de la compétence où le test s'arrête.
3. ✅ **Addition et soustraction posées** (CE1, ADR 0046). Elles existaient déjà, mais l'enfant ne faisait que
   choisir le résultat. Maintenant il écrit chaque chiffre, de droite à gauche, avec la retenue ou la dizaine cassée.
   Vérifié sur l'émulateur, au format tablette et téléphone.

4. ✅ Version 0.8.0 publiée (2026-11-05, build 2008), avec l'accord d'Antsa. Montée 0.7.0 → 0.8.0 vérifiée sur
   l'émulateur : réponses et test de départ conservés.

## Version 0.12.0 (2026-11-07) : publiée avec l'accord d'Antsa

- ✅ Six leçons de 4e et 3e ; installée et lancée sur l'émulateur. ⏳ Pas vue sur la vraie tablette.

## Versions 0.11.1 et 0.11.2 (2026-11-07) : publiées avec l'accord d'Antsa

- ✅ 0.11.1 : « À propos » (contacts, code QR), recherche automatique des mises à jour à l'entrée de l'espace parent ; mise à jour
  0.11.0 → 0.11.1 filmée sur la vraie tablette SM-X135G.
- ✅ 0.11.2 : espace parent au visuel du site (ADR 0059). Guide vidéo d'installation sur le site (ADR 0058).
- ⏳ Vidéo et nouvel espace parent pas vus sur téléphone ; musique pas écoutée.

## Version 0.11.0 (2026-11-07) : publiée avec l'accord d'Antsa

- ✅ `0.11.0+11`, build 2011, 35,8 Mo, publiée par `tool/publish.sh`. Montée 0.10.0 → 0.11.0 vérifiée sur l'émulateur (données
  conservées, espace parent ouvert, leçon de 4e). ⏳ Pas vue sur le téléphone ni sur la vraie tablette.

## Version 1.0.0 (2026-11-07) : publiée avec l'accord d'Antsa

- ✅ Nouvelle règle de numérotation (ADR 0062) : X.Y.Z en chiffres de 0 à 9, comme un compteur ; `tool/version.py --bump`.
- ✅ Français 5e–3e. ⏳ Pas vue sur la vraie tablette.

## Version 0.13.0 (2026-11-07) : publiée avec l'accord d'Antsa

- ✅ Français CM1–6e, diagnostic des prérequis, tableau de bord parent ; montée 0.12.0 → 0.13.0 sur l'émulateur. ⏳ Pas vue sur la vraie tablette.

## Diagnostic et tableau de bord (2026-11-07) — ADR 0061

- ✅ Diagnostic des prérequis directs avant chaque notion nouvelle, rappel si manqué. ✅ Tableau de bord parent (temps, réussite, progrès, à revoir).
- ⏳ Voir avec un enfant si le diagnostic allonge trop la séance.

## Sans âge maximum (2026-11-07, demande d'Antsa) — ADR 0057

- ✅ Réglage âge et classe dans l'espace parent, journée et point de départ adaptés, activité `quiz` (leçons écrites dans le contenu).
- ✅ Première tranche 6e–4e : pourcentages, fraction d'un nombre, nombres relatifs, carrés, racine carrée (7 compétences).
- ✅ 4e–3e (2026-11-07) : équations ax + b = c, Pythagore, fractions irréductibles, notation scientifique, identités remarquables, équations produit nul (6 compétences, programme du cycle 4). « Les nombres » : 46 compétences.
- ✅ Français CM1–6e (ADR 0060) : imparfait, futur, passé simple, conditionnel, impératif, participe passé avec être, attribut ou COD.
- ✅ Français 5e–3e (ADR 0063) : accord sujet-verbe, temps, subjonctif, temps composés, voix passive, subordonnées.
- ✅ Lycée (maths 2de → Terminale, français 2de–1re, Python), sciences, histoire-géographie, anglais au collège (1.0.1).
- ✅ Mondes adaptés à l'âge (ADR 0066, 1.0.2). Grands : plus de leçons de petits, choix de la leçon (ADR 0065).
- ✅ Notations de maths dites en mots (ADR 0067, `lib/audio/spoken.dart`, testé) : « −5 » → « moins 5 », « 3/4 » → « 3 sur 4 »,
  « x² » → « x au carré », intervalles, indices, f′(x). ⏳ À écouter sur la tablette avec `tool/ecoute.py` (elle a été
  débranchée pendant l'essai, 2026-11-08). ✅ Écouté sur la SM-X135G (Whisper + journal du moteur) : « × » → fois,
  « ÷ » → divisé par, « ≤ » → inférieur ou égal à, « f(2) » → f de 2, « u₁ » → u indice 1 ; E(X), P(A) ajoutés ensuite.

## 2026-11-14 — Révision, défi, série, bilan (ADR 0071) et audit de sécurité (ADR 0072)

- ✅ Accueil : rangée « série de jours · À revoir · Défi du jour » ; révision du jour tous domaines mêlés ; question proche
  après une erreur (pastille « On réessaie ») ; bilan de la semaine en phrases, en haut de l'espace parent.
  Vérifié : 281 tests ; émulateur `zanakiantsa_tab` avec `tool/demo_seed.py` (accueil, révision, question proche, bilan).
- ✅ Mise à jour plus visible (demande d'Antsa) : recherche à chaque lancement, pastille « Mise à jour » sur l'accueil et
  point sur le cadenas ; à l'entrée de l'espace parent, la nouvelle version se propose seule dans une fenêtre.
- ✅ Audit : sauvegarde Google coupée, porte parentale limitée, téléchargement de mise à jour durci, identifiants de
  vidéos validés, actions GitHub épinglées. Aucune vulnérabilité connue dans les bibliothèques embarquées (OSV).
- ✅ Clé `~/.android/debug.keystore` mise en lieu sûr hors du poste (Antsa, 2026-11-15).
- ⏳ Reste à tester : SM-X135G (pas de câble le 2026-11-14) ; paysage de la nouvelle rangée ; fin du défi du jour ;
  sauvegarde Google réellement vide ; code parent pour les plus de 10 ans ; catalogue de vidéos signé.

## 2026-11-15 (soir) — Programmes libres

- ✅ **Programmes libres** (ADR 0076) : « Programme libre » et « Mes programmes » dans le code. Le robot dessine (crayon,
  six couleurs nommées, angles de 15° à 180°), répète, joue des notes ; sept idées à changer ; enregistrer, rouvrir,
  supprimer. Vérifié sur l'émulateur (téléphone et densité tablette), 302 tests.
- ✅ Corrigé : les sons fabriqués par l'app (notes, exercices d'écoute) ne s'attendaient pas et se coupaient
  (`bounded`, erreur de type). Vérifié sur l'émulateur : plus aucun « son ignoré ».
- ⏳ Programmes libres sur une vraie tablette, et avec un enfant.

## 2026-11-16 — Figures restantes et blocage après « J'ai compris »

- ✅ 6 nouveaux types de figure : quadrillage du robot, tableau, bande, motifs de carreaux, rectangles à l'échelle, échiquier
  (+ Thalès papillon et non parallèle, droite verticale). 67 questions de plus illustrées (maths 7, échecs 27, code et
  suites 33) ; les tableaux écrits en colonnes de texte sont devenus de vrais tableaux. Test : chaque échiquier montre les
  pièces nommées dans le texte.
- 🐞✅ **Bloquant en 1.1.7** : dans la version publiée, la page restait figée sur la leçon après « J'ai compris » (un
  LayoutBuilder imbriqué, ajouté pour la bulle qui grandit, ne se recalculait plus ; invisible en mode debug). Corrigé et
  vérifié sur l'émulateur en version publiée (trois leçons de suite) ; test `session_layout_test.dart`.
- ✅ Publié en 1.1.8 (build 2034) le 2026-11-17 ; vérifié sur l'émulateur (APK signé : la leçon passe à la question). ✅ Puis (2026-11-17) : triangles d'allumettes, collier de perles
  (rond rouge / carré bleu), rangées de ronds, tables bout à bout avec leurs places, pions seuls sur l'échiquier (règle du
  carré) : 12 questions de plus. ✅ (2026-11-18, accord d'Antsa) vraies cartes Natural Earth (ADR 0079) : 23 questions
  de géographie (continents, océans, France et ses fleuves, outre-mer, Suez, Malacca, Ormuz, mer de Chine) ; vérifié sur
  l'émulateur en version publiée. ✅ Publié en 1.1.9 (build 2035) le 2026-11-19. ⏳ Reste : pile de boîtes (le dessin donnerait la réponse, laissée exprès).

## 2026-11-15 (nuit) — Autres boutiques (demande d'Antsa)

- ✅ Obtainium (https://github.com/ImranR98/Obtainium) : bouton « Ajouter à Obtainium » et marche à suivre sur le site ;
  même APK que le site (même signature, progression gardée). ⏳ Pas essayé sur un vrai appareil avec Obtainium.
- ⛔ IzzyOnDroid, d'après sa règle d'inclusion (https://izzyondroid.org/docs/general/AppInclusionPolicy/) : APK signé avec
  une clé de version (le nôtre l'est avec la clé de débogage), environ 30 Mo par APK (le nôtre : 40,7 Mo), aucun élément
  de pistage ou de publicité dans une app pour enfants (lecteur YouTube, statistiques d'ML Kit), et refus des apps dont
  le code est écrit par une IA (celui-ci l'est, avec Claude). Demande non envoyée.
- ⏸ Google Play remis à plus tard (compte d'Antsa, 12 testeurs × 14 jours, version sans mise à jour intégrée) ; F-Droid
  demanderait une version sans ML Kit et une autre signature ; Aurora Store ne fait que relayer Google Play.

## 2026-11-15 (soir, 2) — Reprise partout, cours sur cahier, bulle lisible, figures (ADR 0078)

- ✅ Reprise après chaque réponse, toutes séances (leçon choisie, vérification des prérequis, défi, test, révision, défi du
  jour) ; bouton « Reprendre » sur l'accueil. Vérifié sur l'émulateur : une réponse, sortie, « question 2 sur 8 », reprise
  sans revoir le cours.
- ✅ Bulle qui grandit au lieu de rétrécir (19/21 points au moins) ; pastille sur deux lignes ; quiz sans texte en double ;
  test de contraste des textes sur fond coloré.
- ✅ Cours sur une page de cahier, exercices sur le décor du monde.
- ✅ 202 questions illustrées (67 figures en maths, figures de code et de suites, images en sciences, histoire-géo,
  lecture, musique). Corrigé au passage : « J'ai compris » restait sans effet dans la version publiée (fondu du fond).
- ✅ Cartes : continents, océans, France, outre-mer, mers — 23 questions avec une vraie carte (Natural Earth, ADR 0079).
- ⏳ Figures manquantes : robot sur quadrillage, échiquier, tableaux, papillon de Thalès, carré vu comme carré.

## 2026-11-15 (nuit) — Défis du robot et relecture des programmes libres

- ✅ **Défis du robot** (ADR 0077) : onze dessins modèles en pointillés (ligne → moulin) ; réussi si le dessin est le même,
  quel que soit le chemin ; la solution la plus courte est proposée comme idée ; défis réussis gardés par enfant.
- ✅ Corrigé après relecture : des « répéter » vides emboîtés figeaient l'app (4^20 tours) → 5000 tours au plus et
  4 boucles emboîtées au plus ; aperçu de « Mes programmes » pas redessiné après un changement de couleur ; deux
  fenêtres « Enregistrer » sur un double toucher ; « Effacer le dernier bloc » grisé sur un programme rouvert ; boucle
  ouverte refermée sans rien dire au lancement ; date abîmée qui vidait toute la liste ; message coupé sous le dessin.
- ✅ Vérifié : 313 tests ; émulateur 800 × 1340 (défi réussi puis marqué « Réussi », essai raté, limite de 4 boucles,
  effacer un bloc d'une idée).
- ✅ Publié en 1.1.6 (build 2032) : tag sur le bon commit (nouveau `tool/publish.sh`), site à jour.
- ⏳ Défis sur une vraie tablette et avec un enfant (les pointillés se voient-ils assez ? l'ordre des défis).

## 2026-11-15 — Essais sur la Xiaomi Pad 7 d'Antsa (Android 16, HyperOS, sans données d'enfant)

- ✅ Vérifié sur la vraie tablette : 1.1.2 → 1.1.3 par l'espace parent (la fenêtre se propose seule ; le parent accorde
  « installer des applis inconnues » et confirme). Leçon « Lire des syllabes » finie, voix Google entendue (lecteur actif
  ≈ 3 s), « Tu as gagné une vidéo ! », vidéo verrouillée puis lue, plein écran paysage et sortie (bouton et touche
  retour) vers le portrait, solide 3D qui tourne au doigt, ajouter et supprimer un enfant, carte « Votre avis » (0 étoile,
  comme le dépôt).
- ✅ Corrigé : l'installation reprend seule au retour du réglage Android, sans retélécharger (vérifié sur l'émulateur).
- ✅ Corrigé : « Pour toi » proposait le secondaire d'Alloprof et des leçons CM1-CM2 à 7 ans (ADR 0075, catalogue en ligne).
- ⚠️ Vu une fois : « App not installed » à la première mise à jour par l'app, juste pendant l'analyse Play Protect ;
  le second essai a réussi, cause non trouvée dans le journal. À surveiller si un parent le signale.
- ⚠️ Android 16 note « background playback would be muted » pour la voix Google (simple avertissement, le son passe) :
  à surveiller dans les prochaines versions d'Android.
- ✅ Essais sur les tablettes et avec les enfants faits par Antsa : « les enfants sont contents » (2026-11-15, son
  retour, pas de compte rendu écrit).

## 2026-11-14 (soir) — Revue de toute l'app : corrigé et reste à corriger

- ✅ Corrigé (284 tests, pas encore essayé sur l'émulateur ni publié) : partie figée quand l'enfant a les Noirs et reprend
  le premier coup du robot ; leçon du pion rendue impossible par un coup permis ; analyse bloquée par un pat ; moteur Maia
  laissé en vie ; dessin libre posé dans « À revoir » ; pastille « On réessaie » sur une notion jamais manquée ; deux séances
  empilées par un double toucher ; progression recalculée des dizaines de fois par affichage ; fin de séance comptée deux
  fois ; question figée si l'enregistrement échoue ; échéances de révision au changement d'heure ; défi du jour qui
  changeait dans la journée ; « 1 compétences » ; arrêt de l'émulateur qui perdait l'installation.
- ✅ Reste de la revue corrigé le même soir : voix coupée (dernière aide, démonstrations), voix des démonstrations
  (casser une dizaine, syllabes, écoute), partage inégal, consigne qui coupait « Bravo », horloge, dénombrer, touchers pendant
  un mauvais coup (échecs, problèmes), `setState` après fermeture ; espace parent : un seul téléchargement de mise à jour,
  « Plus tard » retenu ; voix qui continuait après l'écran ; « Qui joue ? » ; vidéos (portrait rétabli, vues, cache abîmé,
  « cœur ») ; « Lis-moi » ; « Enfant 1 » traduit ; pastilles sur téléphone étroit.
- ✅ Plein écran des vidéos : on en sort toujours (bouton en haut à gauche, retour Android) ; le lecteur n'y rentre plus seul
  en paysage (cause du blocage signalé par Antsa). Vidéos en récompense avant 10 ans (ADR 0073). Note de l'app = étoiles
  GitHub, sur le site et dans l'espace parent (ADR 0074). Ticket n° 1 (chaînes candidates) relu et fermé.
- ✅ Après la 1.1.2 : dessin sans modèle rangé sans être noté ; cibles du corps humain élargies (test `body_test.dart`) et
  croix sur les parties essayées ; programme qui tourne en rond montré en 12 pas ; reprise abandonnée si sa notion est
  acquise ; supprimer un enfant (espace parent, avec confirmation) ; vidéo masquée retirée de « Tout voir » ; fenêtres de
  l'espace parent au thème du cahier (« Ajouter » géant) ; niveaux de « Prendre une pièce non protégée » (CE1) et « Tracer
  les capitales » (GS) alignés sur leurs prérequis ; « 1000 », « le cylindre » et le titre de l'album ne débordent plus.

## Moteurs externes (priorité basse, demandé le 2026-11-05) — ADR 0047 (proposé), ADR 0051 (Maia, accepté)

1. ✅ **Maia** (ADR 0051) : lc0 v0.32.1 compilé pour Android (2,5 Mo, `tool/build_lc0.sh`), poids Maia-1 1100 / 1500 /
   1900, proposés dans « Contre le robot ». Vérifié sur l'émulateur : le moteur se lance, joue 1.e4 puis 2.Cc3 et
   s'arrête quand on quitte la partie. ⏳ Durée d'un coup sur la SM-X135G ; essai avec un enfant ; installation sur le
   téléphone avec ce moteur. L'APK d'essai pèse 35 Mo (bibliothèques extraites, donc stockées compressées).
2. ✅ **Stockfish** (ADR 0053) : Stockfish 11, programme de 993 Ko sans réseau, donc rien à télécharger (au lieu de
   Stockfish 19 et ses 79 Mo). Analyse fine dans la revue des parties : mat permis, mat manqué, coup plus fort. Vérifié sur
   l'émulateur (1.f3 e5 2.g4 Dh4#). ⏳ Durée sur une vraie tablette, partie longue, mémoire ; ❓ choix de la version à
   confirmer par Antsa.
3. ⏳ **Autres domaines** : quels outils ? À préciser avec Antsa ; licence et taille vérifiées avant tout choix.

## Étape 5 — Thèmes suivants ⏳

Lecture/phonologie → écriture manuscrite → algorithmique → échecs/sudoku → photo d'objet → corps humain/nature →
création/dessin → anglais (place à fixer, ADR 0005). Pour chaque thème : revue des 4 piliers, mesure mémoire et APK.
