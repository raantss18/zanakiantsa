# 0114 — Piano : les triolets

- **Date** : 2026-12-09 · **Statut** : accepté (suite de l'ADR 0113, demande d'Antsa : « Les triolets »).
- **Écriture** : « t » dans une cible de rythme = trois croches de triolet (`tripletBeat` = 1/3 de temps chacune),
  un temps en tout ; « t » ne se coupe donc jamais par une barre. Contrôle du contenu : « t » compte un temps.
- **Source** : https://fr.wikipedia.org/wiki/Triolet_(musique) (« trois en l'espace de deux », un triolet de croches
  équivaut à une noire, « 3 » au-dessus ou au-dessous du groupe ; la page ne parle pas de crochet : on n'en met pas).
- **Partition** : trois croches à crochet, « 3 » au-dessus de celle du milieu (`tripletMarks`, par le texte `above`
  du doigté) ; dessous, les syllabes « tri-o-let » (« trip-a-let » en anglais, choix de l'app, **Supposé**).
- **Leçon** `rythme-triolets` (CE1, après la noire pointée) : six rythmes, sans chiffrage puis 2/4, 3/4, 4/4.
- **Vérifié** : 528 tests (triolet frappé en noires refusé) ; émulateur, « 3 » et syllabes, rythme juste → l'étoile.
- **Reste à tester** : SM-X135G, Pad 7 ; trois frappes rapprochées par un enfant (±35 %) ; relecture professeur.
