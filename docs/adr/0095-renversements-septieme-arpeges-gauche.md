# 0095 — Piano : arpèges main gauche, renversements, accord de sol 7

- **Date** : 2026-12-01 · **Statut** : accepté (suite de l'ADR 0094, demande d'Antsa : continuer le piano).
- **Arpèges main gauche** : do, fa, sol majeur et la mineur, une octave, en clé de fa, doigts 5 4 2 1. Ce doigté est
  tiré de la ligne « 5421421 » de https://www.cs.miami.edu/home/burt/music/finger-charts.html. La page ne nomme pas
  les mains : **Supposé**, comme dans l'ADR 0093.
- **Renversements** : l'accord de do à l'état fondamental, au premier renversement (tierce à la basse) et au deuxième
  (quinte à la basse), puis fa (https://fr.wikipedia.org/wiki/Renversement_(musique)). Test : chaque moment est un
  accord majeur rangé, et les trois basses sont présentes.
- **Sol 7** : sol si ré fa, puis l'accord de do (https://fr.wikipedia.org/wiki/Accord_de_septi%C3%A8me_de_dominante).
  Joué renversé, si-ré-fa-sol : sol-si-ré-fa couvre une septième, plus que la sixte qu'un test accorde à une main.
- **Corrigé au passage** (émulateur) : les deux notes voisines d'un accord (fa-sol) se recouvraient. Comme en gravure,
  l'une passe désormais de l'autre côté de la hampe (`headShift`, test).
- **Reste à tester** : sur la SM-X135G et la Pad 7 ; au micro (accord de quatre notes) ; les doigtés d'accords plaqués
  ne sont pas écrits (seul le texte d'aide en parle).
