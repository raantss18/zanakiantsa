# 0123 — Échecs : noter les coups, pièce touchée, parties nulles

**Statut** : accepté (2026-12-11, demande d'Antsa « continue d'enrichir »).

**Contexte** : le cours d'échecs n'avait qu'une leçon en 6e et n'expliquait ni la notation (pourtant utilisée dans
l'app), ni la règle de la pièce touchée, ni toutes les façons de faire nulle (seuls le pat et les 50 coups apparaissaient).

**Décision** : trois quiz, sans nouveau code, tirés des Règles FIDE (1er janvier 2023) : « Noter les coups » (6e,
annexe C ; lettres françaises R D T F C d'après Wikipédia « Notation algébrique »), « Pièce touchée, pièce jouée »
(5e, article 4, présenté comme règle du vrai échiquier), « Quand la partie est nulle » (3e, articles 5.1.2, 5.2, 9.2,
9.6.1, 10.1). L'app écrit le roque O-O, la FIDE 0-0 : la leçon donne 0-0 et cite les deux. Positions et écritures
citées protégées par `app/test/game_test.dart`.

**Reste à tester** : relecture par un joueur ou arbitre de club ; tablettes.
