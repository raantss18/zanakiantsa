# 0129 — L'app s'appelle Zanaka

**Statut** : accepté (2026-12-12, demande d'Antsa : « le nom de l'app, on va le remplacer par Zanaka »).

**Décision** : le nom visible devient **Zanaka** : nom sous l'icône (`android:label`), titre de l'app, logo-texte
(`design/logo/parts.py` → `wordmark.svg`, un seul mot), phrases de l'app (essai de la voix, installation), site, page
atelier, flux des nouvelles, titres des versions GitHub. L'icône « Za » ne change pas.

**Ce qui ne change pas**, pour que les mises à jour continuent d'arriver : l'identifiant Android `mg.zanakiantsa.app`,
la clé de signature, le dépôt `raantss18/zanakiantsa` et l'adresse du site (les apps installées y lisent `release.json`),
les noms de fichiers et les anciens ADR. Comme pour F-iara : le nom change, les identifiants restent.

**Reste à tester** : le nom sous l'icône après mise à jour sur la SM-X135G (Android le reprend de l'APK installé).
