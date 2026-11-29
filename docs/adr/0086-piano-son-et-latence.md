# 0086 — Piano : un son plus agréable et sans retard

- **Date** : 2026-11-29 · **Statut** : accepté (Antsa, sur sa Pad 7 : « le son de l'app est assez désagréable » et « il y
  a de la latence »).
- **Cause** : chaque touche passait par le lecteur général (arrêt de la voix, décodage d'un WAV) ; le son n'avait que six
  harmoniques froides.
- **Décision** :
  - Moteur natif (`PianoEngine.kt`) : notes préparées une fois (calcul hors de l'écran à l'ouverture de l'exercice),
    gardées en mémoire et mélangées en direct dans une sortie AudioTrack 48 kHz en mode faible latence ; plusieurs notes
    à la fois ; une note rejouée s'efface en 15 ms ; la sortie est rendue après 10 s de silence. Le lecteur général
    reste en secours.
  - Son (`piano_sound.dart`) : deux cordes désaccordées par note, frappe au septième de la corde, inharmonicité qui
    croît vers l'aigu, double décroissance (chute puis résonance), bruit de feutre à l'attaque. Toujours fabriqué par
    l'app, rien de téléchargé.
  - Détection : vérification d'octave de YIN ; une note non attendue ne compte que bien nette ; le test « lié » relâche
    la touche comme un pianiste (80 ms après la note suivante).
- **Vérifié** : Pad 7 d'Antsa : « Mieux, ça va » ; journal Android : sortie 48 kHz flottante ouverte. 13 tests de
  détection. **Reste à tester** : SM-X135G ; latence mesurée (pas seulement ressentie).
