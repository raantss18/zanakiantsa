# Le piano — progression (ADR 0082)

> Demande d'Antsa (2026-11-29) : « dans le cours de piano, base-toi intégralement sur la Méthode Rose et trouve un moyen
> au-dessus ». Clavier à l'écran pour tous, et vrai piano écouté au micro (sur l'appareil, rien n'est envoyé).

## Sources et droits

- **Méthode Rose**, Ernest Van de Velde (1862–1951) : notices https://bibliotheques.paris.fr/doc/SYRACUSE/943598 et
  https://www.hebu-music.com/en/musician/ernest-van-de-velde.54957. Mort en 1951 : texte et musique de l'auteur dans le
  domaine public en France depuis le 1er janvier 2022 (CPI L123-1, 70 ans *post mortem*) — **déduction**, à confirmer.
- **On reprend** l'ordre des notions et l'approche (les idées ne sont pas protégées) ; **on ne copie pas** les textes,
  dessins, mises en page, ni les révisions (2005) et illustrations des éditions modernes, toujours protégées. Le nom
  « Méthode Rose » n'apparaît pas dans l'app (marque non vérifiée) : on dit « dans l'ordre des méthodes classiques ».
- **Ordre des degrés** de la 1re année (position de do, clé de sol, clé de fa et position de sol, double portée, dièses,
  croches, extensions et accords, gammes) : blog https://1piano1blog.com/la-methode-rose-de-ernest-van-de-velde/ —
  **Supposé** tant qu'un exemplaire n'a pas été relu.
- **Airs** : seulement des airs traditionnels (Au clair de la lune, Frère Jacques, Ah ! vous dirai-je, maman, Une poule
  sur un mur, Meunier tu dors, Il était une bergère, Le bon roi Dagobert, J'ai du bon tabac, Dodo l'enfant do), mis
  en notes par l'app. Pas de *La Madelon* (protégée, non vérifié). Au-dessus : Czerny op. 599
  (https://imslp.org/wiki/Erster_Lehrmeister,_Op.599_(Czerny,_Carl)), Petit livre d'Anna Magdalena Bach, Burgmüller
  op. 100 — domaine public, mélodies simplifiées par l'app.

## Progression (étapes observables)

| Étape | Ce que l'enfant fait | Nouveau par rapport à avant | Comment l'app le vérifie |
| --- | --- | --- | --- |
| 1. Le clavier | Trouve un do grâce aux groupes de deux touches noires ; nomme do ré mi fa sol | La géographie du clavier | « Touche un do » ×5, à des octaves différentes |
| 2. Position de do, main droite | Joue do-ré-mi-fa-sol avec les doigts 1 à 5 | Doigtés numérotés | Suite jouée juste et dans l'ordre (écran ou micro) |
| 3. Lire en clé de sol | Lit do à sol sur la portée | Du nom à la note écrite | Note montrée → touche jouée ; 8 sur 10 |
| 4. Ronde, blanche, noire | Tient 4, 2, 1 temps avec la pulsation | La durée | Tape le rythme avec le métronome (écart < 25 %) |
| 5. Premiers airs main droite | Au clair de la lune, Frère Jacques | Enchaîner hauteur et durée | Air joué en entier, l'app attend la bonne note |
| 6. Main gauche et clé de fa | Position de do grave, lit en clé de fa | L'autre main, l'autre clé | Comme 3, en clé de fa |
| 7. Position de sol | Déplace la main, sol-la-si-do-ré | Changer de position | Air en position de sol |
| 8. Deux mains | Main gauche en notes tenues sous la mélodie | Coordination | Deux portées ; au micro, note de la mélodie seulement |
| 9. Dièses et bémols | Touche noire nommée fa♯, si♭ | Altérations | Note altérée montrée → touche |
| 10. Croches et noire pointée | Deux croches par temps | Subdivision | Rythme tapé |
| 11. Accords et extensions | Accord do-mi-sol, intervalles | Plusieurs notes ensemble | Accord sur l'écran (pas au micro : une seule note détectée) |
| 12. Gammes majeures | Do, sol, ré, fa majeur, passage du pouce | Tonalité | Gamme jouée juste |
| **Au-dessus** 13–16 | Petites études (esprit Czerny op. 599), menuet (Petit livre d'Anna Magdalena), pièce de Burgmüller simplifiée | Style, nuances, phrasé | Morceau joué juste ; nuances p/f à l'écran |

**Points où l'on bloque** (à surveiller) : 2→3 (savoir jouer sans lire : l'app cache le nom des touches petit à petit) ;
5→6 (la clé de fa semble « décalée » : comparer les deux portées côte à côte) ; 7→8 (deux mains : d'abord chaque main
seule, puis ralenti).

## Trois approches selon l'âge (ADR 0066)

- **Jusqu'à 7 ans** : chaque note a une couleur **et** son nom écrit (jamais la couleur seule) ; la voix dit tout ; pas de
  portée avant l'étape 5 ; airs courts ; récompense par l'histoire du monde. Étapes 1 à 5 (puis 6–8 s'il avance).
- **8 à 11 ans** : défis courts (« 3 notes sans erreur »), portée dès l'étape 3, noms des touches qui s'effacent, tempo
  qui monte.
- **12 ans et plus** : solfège direct (noms, clés, intervalles), théorie expliquée, pas d'histoires d'enfant ; peut
  sauter des étapes avec « Je sais déjà ».

## Le micro (Vérifié / Supposé / Reste à tester)

- Méthode : YIN (de Cheveigné & Kawahara, JASA 2002, doi:10.1121/1.1458024) écrit dans l'app, sur l'appareil ; on
  ignore ~40 ms après l'attaque et on ne valide que la note attendue à ±50 cents (**Supposé**, à mesurer).
- Les apps comparables attendent la bonne note avant d'avancer (Flowkey : https://hub.yamaha.com/flowkey-and-the-yamaha-clavinova)
  et conseillent d'approcher l'appareil d'un piano acoustique (https://help.flowkey.com/en/articles/651003-can-i-use-an-acoustic-piano-with-flowkey).
- **Reste à tester** : précision sur un vrai piano et sur la tablette ; permission micro demandée seulement au premier
  « Jouer sur mon piano ».

## Du tout début au plus avancé (demande d'Antsa du 2026-11-29)

> « De la base au plus avancé possible, avec les accords, des chansons et des partitions, les improvisations, de façon très
> progressive : cours, exercices et entraînement, comme dans les échecs. »

Comme aux échecs, trois portes dans le domaine Piano :

1. **Cours** (comme les leçons d'échecs) : une notion à la fois, idée + exemple joué, puis exercices (ce qui existe).
2. **Exercices** : les questions de chaque leçon, révisées ensuite (boîtes de Leitner, ADR 0007).
3. **Entraînement** (comme la partie contre le robot) :
   - **Mes partitions** : un recueil d'airs du domaine public, chacun en plusieurs niveaux (main droite, puis main gauche
     en notes tenues, puis deux mains, puis accompagnement en accords) ; l'app affiche la portée qui défile, attend la
     bonne note (au toucher ou au micro), puis propose « en mesure » avec le métronome ; étoiles par justesse et rythme.
   - **Improviser** : une boucle d'accompagnement jouée par l'app (do – fa – sol – do, puis d'autres grilles) ; l'enfant
     joue ce qu'il veut sur les notes proposées (pentatonique, puis gamme, puis notes de l'accord) ; l'app colore les
     notes qui « vont bien » et rejoue son improvisation.
   - **Défi du jour piano** : 5 questions mêlées (lecture, rythme, accords, oreille).

### Suite de la progression (après les étapes 1 à 12)

| Bloc | Notions, dans l'ordre | Entraînement |
| --- | --- | --- |
| Lecture | lire do3–do5 sur deux portées ; notes supplémentaires ; lecture rapide (« flash ») | partitions niveau 1 |
| Rythme | silences (soupir, demi-pause, pause) ; mesures 2/4, 3/4, 4/4 ; liaisons ; croches pointées ; triolets | taper au métronome |
| Oreille | monter ou descendre ; même note ou pas ; reconnaître do-mi-sol ; intervalles (seconde à octave) | dictée de 3 notes |
| Accords | quinte (do-sol) ; accord parfait majeur do-mi-sol ; mineur la-do-mi ; accords de do, fa, sol ; renversements ; septième | accompagner une chanson (I-IV-V) |
| Gammes | do, sol, ré, fa, si♭ majeur ; passage du pouce ; la, mi, ré mineur ; arpèges | gamme au métronome |
| Deux mains | notes tenues à gauche ; quintes à gauche ; basse d'Alberti ; mains alternées | partitions niveau 2-3 |
| Nuances et style | p, f, crescendo ; legato, staccato ; tempo | morceaux « au-dessus » |
| Improviser | pentatonique sur touches noires ; question-réponse ; sur do-fa-sol-do ; blues en do ; grilles mineures | boucles d'improvisation |
| Au-dessus | études dans l'esprit de Czerny op. 599, menuets du Petit livre d'Anna Magdalena, Burgmüller op. 100 (simplifiés par l'app) | partitions niveau 4-5 |

Selon l'âge, comme pour le reste (ADR 0066) : jusqu'à 7 ans, couleurs + noms, airs courts, voix, pas de solfège écrit
avant la lecture ; 8–11 ans, défis courts et lecture progressive ; 12 ans et plus, théorie directe (degrés, I-IV-V),
on peut sauter avec « Je sais déjà ».

**Supposé** : cet ordre suit l'usage des méthodes classiques ; à faire relire par un professeur de piano.
