# 0090 — Trois interfaces par âge : 5-10, 11-14, 15 ans et plus

- **Date** : 2026-11-29 · **Statut** : accepté, remplace les tranches de l'ADR 0066 (demande d'Antsa : « chaque catégorie
  d'âge a son propre interface » ; choix d'Antsa aux quatre questions).
- **Tranches** (`bandForAge`) : petits 5-10 ans, moyens 11-14 ans, grands 15 ans et plus.
- **Mondes** : 5-10 garde les six mondes enfantins (selon le genre, ADR 0014) ; 11-14 prend mission Mars, le studio, le
  tour du monde ; 15+ reçoit trois mondes technologiques et studieux, de nuit : le labo de code (Noa), la station
  orbitale (Iris), le centre de recherche (Lina), faits d'images déjà dans l'app ; leurs histoires sont des récits de
  projet sans chiffres ni faits à vérifier. Expédition, laboratoire, océan sont retirés (un enfant qui y était passe au
  premier monde de sa tranche). Contrastes vérifiés (`tool/contrast.py`, AA).
- **Titres** : cursive d'écolier (Playwrite FR) de 5 à 10 ans pour les titres, les noms des activités du jour et
  l'histoire de l'accueil ; les questions restent en lettres d'école ; Fredoka de 11 à 14 ans ; Andika sobre, d'une seule
  couleur, à partir de 15 ans.
- **Son par défaut** (tant que personne n'a choisi) : voix et musique de 5 à 10 ans ; voix sans musique de 11 à 14
  (« moins de son ») ; ni voix ni musique à partir de 15 ans (le haut-parleur de la bulle lit sur demande).
- **Temps** : choix jusqu'à 1 h 30 (5-10), 3 h (11-14) ; « Sans limite » proposé, jamais imposé, à partir de 15 ans
  (pas de temps visé ni de « journée finie », le temps joué reste dans le bilan).
- **Activités par jour** : 3, 4, 6 (tourniquet pondéré par les horaires de la classe, ADR 0069) ; à partir de 4, des
  lignes compactes, sur deux colonnes sur tablette, la page défile ; la mise en page à trois cartes est inchangée.
- **Corrigé au passage** : « a joué 1 jours », « la classe de Enfant 1 », « ce que Enfant 1 connaît », « plus petit que
  un tiers ». Code : l'entrée par les programmes écrits de 6e vaut dès 11 ans (tranche des moyens).
- **Vérifié** : `test/age_bands_test.dart`, `worlds_test`, `universe_test`, `floor_test` (385 tests) ; émulateur à 5 ans
  (cursive), 11 ans (Mars, 4 activités), 16 ans (labo de code, 6 activités, 3 h et « Sans limite » proposés).
- **Reste à tester** : tablette ; un enfant de chaque âge ; la voix coupée par défaut à 15 ans sur un appareil neuf.
