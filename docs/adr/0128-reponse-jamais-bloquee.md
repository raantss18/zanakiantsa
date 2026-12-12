# 0128 — Une réponse ne bloque jamais la séance

**Statut** : accepté (2026-12-12, signalement d'Antsa : « même si on donne la bonne réponse, ça bloque » dans les QCM du jour).

**Cause** : après une réponse, la séance attendait la fin de chaque phrase (bravo, explication, encouragement). Un moteur
de synthèse qui ne signale pas la fin d'une phrase (flutter_tts 4.2.5 n'attend que `onDone`) faisait attendre la limite
de sécurité de chaque phrase (2,5 s + 150 ms par caractère) : jusqu'à 30 s d'écran figé, sans bouton publié pour avancer.
Après une erreur, les réponses étaient aussi refusées tant que l'aide parlait : la bonne réponse touchée alors ne faisait rien.

**Décision** : (1) la fin d'une réponse attend au plus 3 à 12 s selon la longueur du texte (`Attempt.answerCap`,
`waitAtMost`), quelle que soit la voix ; (2) un bouton « Suivant » apparaît pendant ce temps et passe tout de suite ;
(3) l'aide après une erreur se dit sans bloquer : une nouvelle réponse la coupe ; (4) une question qui ne se prépare pas
est sautée au lieu de rester à l'écran (`_safeNext`). Gardé par `test/answer_flow_test.dart`.

**Reste à tester** : sur la SM-X135G et le Pad 7 (moteurs de voix réels), avec un enfant.
