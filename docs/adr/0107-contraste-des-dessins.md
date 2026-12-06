# 0107 — Contraste des dessins mesuré

- **Contexte** : charte d'illustration (ADR 0105, « Reste à tester »), « Oui, continue » d'Antsa (2026-12-07). Règle
  WCAG 2.1, critère 1.4.11 : un élément graphique utile se détache de ce qui l'entoure à 3:1 au moins
  (https://www.w3.org/WAI/WCAG21/Understanding/non-text-contrast.html).
- **Mesure** : les contours des parties passaient tous (3,5 à 9,3:1), sauf l'os sur la radiographie (2,97). L'anneau
  doré seul faisait 2,0 à 2,7:1, la paroi de la cellule végétale 2,5, le bord de la vacuole 2,15, la vessie 1,85.
- **Décision** : anneau doré bordé de brun `goldEdge` #865300 (4,9 à 6,5:1), une seule fonction `paintHalo` pour les
  quatre dessins ; contour des os assombri à 0,5 ; paroi bordée de #558B2F ; vacuole #4E7FA0 ; vessie #99883F.
- **Vérifié** : `test/contrast_test.dart` garde chaque couple ; 506 tests passent ; capture `docs/captures/contraste-0107.png`.
- **Supposé** : un remplissage pâle (ex. poumons 1,6:1 sur la peau) suffit puisque son contour, lui, passe 3:1.
- **Reste à tester** : lecture sur la vraie tablette en plein soleil.
