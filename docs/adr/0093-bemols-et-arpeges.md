# 0093 — Piano : les bémols sur la portée, gammes de fa et si♭, arpèges

- **Date** : 2026-11-30 · **Statut** : accepté (suite de l'ADR 0092, demande d'Antsa : continuer le piano).
- **Bémols** : une note écrite « sib4 » ou « si♭4 » dans le contenu reste un si♭. Sur la portée, elle prend la place du
  si, avec un ♭ dessiné à la main (le caractère des polices était minuscule). Son nom est « si♭ » (« B♭ »), et la voix
  dit « si bémol » ; « fa♯ » se dit désormais « fa dièse » (avant, le signe était laissé au moteur de voix).
  Sans bémol écrit, une touche noire reste un dièse, comme avant.
- **Gammes** : fa majeur 1 2 3 4 1 2 3 4 et si♭ majeur 2 1 2 3 1 2 3 4, main droite (https://pianoscales.org/major.html).
  Le pouce peut donc passer sous le 2, le 3 ou le 4 (tests).
- **Arpèges** : do, fa, sol majeur et la mineur, une octave, doigts 1 2 3 5. Cette octave est tirée de la ligne
  « 1231235 » de https://www.cs.miami.edu/home/burt/music/finger-charts.html. La page ne dit pas quelle ligne est la main
  droite : **Supposé**, c'est l'usage courant.
- **Corrigé au passage** (émulateur) : sur une partition étroite, le défilement poussait la première note sous la clé,
  et son ♭ était caché ; une altération qui défile sous la clé n'est plus dessinée à moitié.
- **Reste à tester** : sur la SM-X135G et la Pad 7 ; avec la voix (« si bémol ») ; au micro.
