# 0118 — Piano : le legato (liaison d'expression)

- **Date** : 2026-12-10 · **Statut** : accepté (demande d'Antsa : « le legato »).
- **Sources** : https://fr.wikipedia.org/wiki/Legato (notes liées, sans silence) ; https://en.wikipedia.org/wiki/Legato
  (une très légère interruption reste permise) ; https://en.wikipedia.org/wiki/Slur_(music) (arc sur des hauteurs
  différentes, ≠ liaison de prolongation ; sous les notes quand les hampes montent, au-dessus sinon).
- **Écriture** : mode `legato`, « (do4 ré4 mi4) » = liaison ; points de staccato permis hors liaison. Contrôle : au
  moins une liaison de deux notes, jamais deux hauteurs égales de suite, pas de point dedans, pas d'imbrication.
- **Juge du toucher** (`ArticulationJudge`, testable sans écran, aussi pour le staccato) : sous la liaison, la note
  suivante s'enfonce avant que la précédente se relâche, ou au plus 80 ms après (**Supposé**) ; sinon une phrase
  écrite, et on reprend à la note d'avant. Doigts qui se chevauchent : conseil d'usage, non sourcé (**Supposé**).
- **Modèle** : la note liée sonne 60 ms de plus que sa durée, sans silence. Leçon `legato` (CE1, après le staccato).
- **Vérifié** : 536 tests ; émulateur (deux doigts envoyés par `sendevent`) : chevauchement → l'étoile ; silence →
  la phrase ; arc sous les notes en paysage et en portrait.
- **Reste à tester** : tablettes, enfant (80 ms ?), vrai piano (micro : notes seulement), relecture professeur.
