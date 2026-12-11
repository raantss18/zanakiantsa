# 0126 — Leçons dessinées à la main : des tracés rejoués, pas des vidéos

**Statut** : accepté (2026-12-11, choix d'Antsa : « Tracés rejoués »).

**Contexte** : Antsa veut, à chaque leçon, un dessin fait à la main qui se trace peu à peu, dans l'esprit des vidéos
de B-Fianarana (« apprendre autrement »), sans alourdir l'app (41 Mo, plafond 60 Mo, 518 leçons, hors ligne). Mesuré :
une vidéo de 16 s pèse 875 Ko (71 Ko en AV1 sans son), une image clé 18 à 36 Ko : trop pour toutes les leçons.

**Décision** : le dessin est gardé comme une suite de traits (`content/<domaine>/<id>.trace.json` : couleur, largeur,
points sur une feuille 1000 × 750) et l'app le retrace à la vitesse d'un crayon pendant que l'idée du cours est dite
(`core/trace.dart`, `ui/trace_view.dart`). 60 Ko au plus par tracé, vérifié par `build_content.dart`. Toucher la
feuille le rejoue ; animations réduites : dessin montré fini. L'auteur est écrit sous le dessin (« Dessin : … »).
Le dessinateur travaille dans une page web, `site/atelier/` (souris, doigt ou stylet), qui télécharge le fichier :
rien d'autre ne quitte son appareil. Les vidéos sources restent hors du dépôt (`videos/`, ignoré).

**Reste à tester** : un vrai dessin de B-Fianarana (stylet, ombrages : poids réel) ; tablettes ; paysage.
