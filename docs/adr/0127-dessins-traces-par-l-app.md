# 0127 — À chaque leçon, l'app trace ses propres dessins

**Statut** : accepté (2026-12-11, choix d'Antsa : « l'app anime ses propres dessins, sur tous les cours »).

**Contexte** : l'esprit des vidéos de B-Fianarana (un objet de tous les jours qui se dessine, puis la notion) doit se
retrouver dans toutes les leçons sans attendre un dessin à la main pour chacune, et sans alourdir l'app (ADR 0126).

**Décision** : une leçon nomme une à trois images de `assets/art` (`dessin: ["1f95a", "1f423"]`). Pendant que l'idée
du cours est dite, l'app les trace l'une après l'autre : contour au crayon, forme après forme, puis la couleur
(`ui/sketch_view.dart`, 2,8 s par image ; toucher rejoue ; animations réduites : image finie). Les images sont lues et
retracées sur l'appareil : aucun fichier ajouté, seulement `path_parsing`, déjà présent avec `flutter_svg`. Un tracé
fait à la main (`<id>.trace.json`, ADR 0126) passe devant le dessin de l'app. `build_content.dart` vérifie les images
et exige une « idee ». Images Twemoji, CC BY 4.0 (`assets/art/LICENCE`), retracées sans changer leurs formes.

**Reste à tester** : tablettes, paysage ; pertinence de chaque choix d'image, à relire avec Antsa et des enseignants.
