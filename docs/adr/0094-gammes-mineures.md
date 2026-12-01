# 0094 — Piano : les gammes mineures

- **Date** : 2026-12-01 · **Statut** : accepté (suite des ADR 0092 et 0093, demande d'Antsa : continuer le piano).
- **Leçons** : la mineur main droite (naturelle, puis harmonique avec sol♯), la mineur main gauche (clé de fa), puis
  mi mineur (fa♯, ré♯) et ré mineur (si♭, do♯) harmoniques, une octave.
- **Source** : notes et doigtés de https://pianoscales.org/minor.html et https://pianoscales.org/minor-harmonic.html.
  Main droite 1 2 3 1 2 3 4 5, main gauche 5 4 3 2 1 3 2 1, les mêmes en naturelle et en harmonique (Vérifié).
- **Tests** : tons et demi-tons de la mineure naturelle (2 1 2 2 1 2 2) ou harmonique (2 1 2 2 1 3 1). Le pas d'un ton
  et demi entre la 6e et la 7e note est permis dans les leçons mineures. En ré mineur, si♭ s'écrit en bémol et do♯ en dièse.
- **Corrigé au passage** (émulateur, paysage) : sur une partition étroite, la note en cours était placée trop près de
  la clé, et son ♯ disparaissait (fa♯ de mi mineur). La note en cours garde désormais la place d'une altération
  (`scoreScroll`, test).
- **Supposé** : faire suivre la mineure naturelle par l'harmonique, c'est l'ordre courant des méthodes (non vérifié).
- **Reste à tester** : sur la SM-X135G et la Pad 7 ; au micro ; mineure mélodique (non faite).
