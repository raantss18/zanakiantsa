# 0108 — Piano : la pause et le demi-soupir

- **Date** : 2026-12-08 · **Statut** : accepté (suite de l'ADR 0097, demande d'Antsa : continuer le piano).
- **Leçon** `rythme-pause-demi-soupir` (CE1), après les croches : « s4 » pause, « s0.5 » demi-soupir.
- **Source** : https://fr.wikipedia.org/wiki/Silence_en_musique. **Vérifié** : la pause va avec la ronde, le
  demi-soupir avec la croche. La page dit aussi que la pause est un « silence durant toute une mesure ».
- **Supposé, à faire relire** (la page ne le dit pas) : pause suspendue sous la ligne, demi-pause posée dessus ; dessin
  du demi-soupir (rond plein et trait penché).
- **Sans barres de mesure** : un silence suit la note d'avant (ADR 0098). Une pause qui remplit une mesure entière
  viendrait juste après une barre, ce qui est refusé. La pause dure donc quatre temps ici ; la pause d'une mesure en
  3/4 n'est pas encore enseignée.
- **Corrigé au passage** (émulateur SM-X135G) : sur l'accueil, un nom de domaine sur deux lignes poussait le bouton
  hors de la carte (débordement de 16 à 24 px). Le nom rétrécit maintenant (`wideCardColumn`, test).
- **Tests** : lecture, noms, attente, cibles de la leçon ; dessin (pause sous la ligne, demi-pause dessus).
- **Reste à tester** : SM-X135G et Pad 7 ; frappé par un enfant (un demi-soupir est court, tolérance ±35 %).
