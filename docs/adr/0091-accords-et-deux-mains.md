# 0091 — Piano : accords et deux mains, sur deux portées

- **Date** : 2026-11-30 · **Statut** : accepté (suite de la demande d'Antsa : piano « de la base au plus avancé », avec les
  accords ; étapes 8 et 11 de `docs/piano.md`, ordre de la Méthode Rose, ADR 0082).
- **Mode `accord`** : une cible est une suite de moments, les notes d'un moment liées par « + », une durée après « : »
  (« do3+do4 mi4:2 »). À l'écran, les notes d'un moment se jouent ensemble ou l'une après l'autre, dans n'importe quel
  ordre (taper trois touches à la fois est difficile pour un enfant, **Supposé**). Au micro, la note du haut suffit : la
  détection n'entend qu'une note à la fois (ADR 0083).
- **Deux portées** dès que la main gauche (sol3 ou plus grave) et la main droite (do4 ou plus haut) jouent : clé de sol
  au-dessus, clé de fa en dessous, reliées ; un si3 sous un accord de main droite reste en clé de sol.
- **Quatre leçons** : les deux mains chacune son tour, les deux mains ensemble (octaves, mouvement contraire, basse sous
  « Au clair de la lune »), accords de do, fa, sol (renversés pour que la main bouge à peine), majeurs et mineurs. Tests :
  chaque main tient dans cinq doigts, accords justes.
- **Corrigé au passage** (vu sur l'émulateur au format SM-X135G) : une activité réduite pour tenir ne recevait plus les
  touchers dans son bas (le clavier) ; au piano sur un écran bas (< 560 dp), le texte passe à gauche, sinon la bulle ne
  laissait que 80 dp à la partition ; les noms des activités de l'accueil passent sur deux lignes avant de rétrécir.
- **Reste à tester** : sur la SM-X135G et la Pad 7 ; avec des enfants (deux mains d'abord lentement).
