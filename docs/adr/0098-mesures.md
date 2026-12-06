# 0098 — Piano : les mesures (chiffrage 2/4, 3/4, 4/4 et barres de mesure)

- **Date** : 2026-12-06 · **Statut** : accepté (suite de l'ADR 0097, demande d'Antsa : continuer le piano).
- **Leçon** `rythme-mesures`, après les silences : des rythmes à 2, 3 ou 4 temps, avec le chiffrage écrit à la place de
  la clé et une barre entre les mesures. Source : https://fr.wikipedia.org/wiki/Mesure_(musique) (barres verticales
  qui partagent la musique en durées égales ; chiffrages 3/4 et 4/4 en exemple, **Vérifié**). « Le 4 du bas = la
  noire » vient de la section « Chiffrage traditionnel » de la même page, lue seulement en résumé : **Supposé**.
- **Format** : `"3/4 2 s1 | 1 1 1"` — chiffrage facultatif en tête, `|` pour chaque barre. `tool/build_content.dart`
  refuse une mesure qui ne remplit pas le chiffrage (silences compris), une barre sans chiffrage, moins de deux
  mesures, et un silence juste après une barre (il se dessinerait avant elle).
- **Pas de barre finale** : la source ne la décrit pas en fin de morceau ; non dessinée.
- **Tests** : chiffrage et barres lus, chaque mesure de la leçon remplit son chiffrage, les trois chiffrages présents,
  place de la barre dans la mise en page, dessin étroit et large.
- **Reste à tester** : sur la SM-X135G et la Pad 7 ; au micro ; avec des enfants (compter « un » après la barre).
