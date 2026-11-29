# 0089 — La carte de progression

- **Date** : 2026-11-29 · **Statut** : accepté (innovation choisie par Antsa : « carte de progression »).
- **Décision** : dans chaque domaine, la carte « Ma carte » (`ui/progress_map.dart`) montre un chemin qui serpente,
  classe par classe (bande avec le nom de la classe), une étape par notion visible (ADR 0081 : sa fenêtre et la classe
  suivante, fermée). États, chacun avec icône et mot (jamais la couleur seule) : Acquise (coche verte), Tu es ici (la
  notion à apprendre, plus grande, en bleu ; la carte s'ouvre centrée dessus), En cours, À découvrir, Bientôt (cadenas,
  chemin en pointillé). Toucher une étape ouverte lance la leçon comme « Choisir ma leçon » (diagnostic, cours, reprise).
- **Vérifié** : émulateur (Les nombres en GS : chemin, « Tu es ici », CP fermé ; toucher une étape lance la leçon avec la
  vérification du prérequis) ; traductions (`test/l10n_test.dart`). Corrigé au passage : le chemin passait sur les noms
  (fond clair dessous) et seule la forme visible d'une étape répondait au toucher.
- **Reste à tester** : tablette ; avec des enfants (motive-t-elle sans comparer ?).
