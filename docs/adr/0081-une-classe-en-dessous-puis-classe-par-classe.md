# 0081 — Une classe en dessous, puis classe par classe

- **Date** : 2026-11-29 · **Statut** : accepté, remplace la fenêtre de l'ADR 0070 (demande d'Antsa : « pour la classe de
  CM1, à partir d'une classe antérieure, de CM1, et si l'enfant est avancé, ça se débloque au fur et à mesure » ; choix
  « dessus après sa classe »).
- **Décision** :
  - **Plancher** = classe − 1 (`floorForClass`) : un CM1 voit le CE2 et le CM1 ; plus bas est tenu pour acquis.
    Conséquence voulue : à 10 ans, plus d'aigu et de grave de maternelle ; à 12 ans, plus de domaine « Les sons ».
  - **Plafond** = sa classe au départ ; la classe suivante (et elle seule) s'ouvre quand tout ce qui est en dessous est
    acquis dans ce domaine, puis la suivante, sans limite (`Progress.ceiling`). Hors école : même règle depuis l'entrée
    de sa tranche (ADR 0069).
  - « Choisir ma leçon » montre aussi la classe juste au-dessus, fermée (« Bientôt : finis d'abord les leçons d'en
    dessous ») : l'enfant voit ce qui l'attend.
- **Vérifié** : `test/floor_test.dart` (CM1 → CE2 ; 6e : CM2 à 6e, puis la 5e seule quand tout est acquis ; aigu-grave
  absent à 10 ans). **Reste à tester** : vraie tablette ; avis d'enseignants sur le plancher à une classe.
