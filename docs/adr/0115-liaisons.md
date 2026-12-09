# 0115 — Piano : les liaisons de prolongation

- **Date** : 2026-12-09 · **Statut** : accepté (suite de l'ADR 0114, demande d'Antsa : « Les liaisons »).
- **Écriture** : « 2~ » dans une cible de rythme = la note liée à la suivante (`ties`), une barre permise entre les
  deux. Contrôle du contenu : la liaison va vers une note (pas un silence, pas un triolet), jamais en dernier.
- **Source** : https://fr.wikipedia.org/wiki/Liaison_de_prolongation (« la deuxième note n'est donc pas attaquée »,
  durée = somme des figures liées, le signe « peut enjamber une barre de mesure »). Arc dessiné au-dessus des têtes :
  la page ne dit pas de quel côté, choix de l'app (**Supposé**).
- **Frappe** : la note liée ne se frappe pas ; l'écart attendu court jusqu'à la fin de la note liée (`tapGaps`). Le
  modèle ne la rejoue pas. Dite « blanche liée » (« half note tied »).
- **Leçon** `rythme-liaisons` (CE1, après la noire pointée) : six rythmes, toujours au moins trois frappes (avec deux,
  un seul écart, tout tempo passerait : vu sur l'émulateur, « 4/4 4~ | 2 2 » remplacé).
- **Vérifié** : 529 tests ; émulateur, l'arc, l'arc par-dessus la barre, trois frappes justes → l'étoile.
- **Reste à tester** : SM-X135G, Pad 7 ; un enfant qui tient sans frapper (±35 %) ; relecture professeur.
