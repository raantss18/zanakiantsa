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
