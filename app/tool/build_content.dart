// Compile et valide le contenu : content/**/*.yaml → app/assets/content/*.json + docs/voix/script.csv.
// Usage (depuis app/) : dart run tool/build_content.dart [--check]
// --check : échoue si les fichiers générés ne correspondent pas au contenu (CI).
import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'package:zanakiantsa/core/trace.dart';

const schemaVersion = 1;
const activities = {
  'denombrer': {'min', 'max', 'objet'},
  'composer': {'cible_min', 'cible_max', 'depart_min', 'depart_max'},
  'calcul': {'forme', 'total_max'},
  // ADR 0019
  'choisir': <String>{},
  'motif': {'base'},
  'ecouter': {'dimension', 'mots'},
  'echecs': {'piece', 'etoiles'},
  'dessin': <String>{},
  // ADR 0021 (cycle 2)
  'batonnets': {'mode', 'min', 'max'},
  'groupes': {'par_max', 'total_max'},
  'tables': {'tables'},
  'partage': {'par_max'},
  'paquets': {'par_min', 'par_max', 'paquets_max', 'total_max'},
  // ADR 0023
  'programmer': {'mode', 'grille', 'min', 'max'},
  // ADR 0024
  'solide': {'solides'},
  'planetes': <String>{},
  'corps': <String>{}, // `vue` facultative : squelette | organes (ADR 0101)
  // ADR 0031
  'syllabes': <String>{},
  'lettre': {'mode'},
  'tracer': {'style', 'lettres'},
  // ADR 0035 (CE1)
  'multibase': {'min', 'max'},
  'posee': {'op', 'min', 'max'},
  'heure': {'minutes'},
  // ADR 0036 (suites de nombres)
  'suite': {'pas', 'max'},
  // ADR 0040 (problèmes d'échecs sur de vraies positions)
  'probleme': {'theme'},
  // ADR 0041 (blocs : boucles et conditions)
  'blocs': {'mode'},
  // ADR 0056 (fractions)
  'fraction': {'mode', 'denominateurs'},
  // ADR 0057 (questions écrites, collège)
  'quiz': <String>{},
  // ADR 0082 (piano)
  'piano': {'mode', 'cibles'},
};
const sceneTargets = {
  'planetes': {'mercure', 'venus', 'terre', 'mars', 'jupiter', 'saturne', 'uranus', 'neptune'},
  'corps': {'tete', 'cou', 'tronc', 'bras', 'mains', 'jambes', 'pieds'},
};
/// ADR 0101 : les vues sous la peau de l'activité `corps` (comme `insideViews` de lib/activities/inside.dart).
const insideTargets = {
  'squelette': {'crane', 'colonne', 'cotes', 'bassin', 'os-bras', 'os-jambes', 'epaule', 'coude', 'poignet', 'hanche', 'genou', 'cheville'},
  'bras': {'biceps', 'triceps', 'humerus', 'avant-bras', 'coude'},
  'organes': {'cerveau', 'bouche', 'oesophage', 'poumons', 'coeur', 'foie', 'estomac', 'intestin-grele', 'gros-intestin'},
  // ADR 0104
  'nerveux': {'cerveau', 'moelle', 'nerfs', 'yeux'},
  'visage': {'yeux', 'oreilles', 'nez', 'langue', 'mains'},
  // ADR 0106
  'reproducteur': {'ovaires', 'trompes', 'uterus', 'vagin', 'testicules', 'spermiductes', 'prostate', 'penis'},
};
const solidIds = {'cube', 'pave', 'boule', 'cylindre', 'cone', 'pyramide'};
/// Activités dont les questions sont écrites dans `items`.
const withItems = {'choisir', 'dessin', 'planetes', 'corps', 'syllabes', 'probleme', 'quiz'};
const letterModes = {'nom', 'casse', 'cursive', 'initiale', 'syllabe'};
const dimensions = {'hauteur', 'intensite', 'duree', 'tempo'};
const pieces = {'r', 'b', 'q', 'k', 'n', 'p'};
/// ADR 0082 : modes de l'activité piano, et airs connus de `lib/core/piano.dart` (melodies).
// `oreille` (ADR 0096) : l'app joue des notes sans les montrer, l'enfant les retrouve au clavier.
// `lecture` (ADR 0109) : des notes à la suite sur la partition, sans leur nom (deux portées si elles vont des deux côtés).
const pianoModes = {'trouver', 'suite', 'lire', 'lecture', 'air', 'rythme', 'accord', 'oreille', 'nuance', 'staccato', 'legato'};
const pianoMelodies = {'clair-de-la-lune', 'frere-jacques'};
const chessModes = {'etoiles', 'prise', 'echec', 'mat'};
const requiredPhrases = {'consigne', 'question', 'indice', 'exemple', 'demonstration', 'bravo'};
final placeholder = RegExp(r'\{(\w+)\}');
const allowedPlaceholders = {
  'n', 'a', 'b', 'objet', 'objets', 'contenant', 'un', 'Chacun', 'prenom', //
  'texte', 'bonne', 'explication', 'mot', 'rep', 'choisi', // variables d'activité (ADR 0019, 0048)
  'dizaines', 'unites', 'reste', // bâtonnets (ADR 0021)
  'lettre', // lire et écrire (ADR 0031)
  'centaines', 'heure', // CE1 (ADR 0035)
  'pas', // suites de nombres (ADR 0036)
  'frac', 'frac2', 'plus', // fractions (ADR 0056)
};

/// Une image doit exister dans assets/art (Twemoji, licence dans assets/art/LICENCE.txt).
void checkArt(String where, String code) {
  final file = File('assets/art/$code.svg');
  if (!file.existsSync()) return fail(where, 'image absente : assets/art/$code.svg');
  // Dessins propres à Zanaka (ADR 0130) : seulement ce que le crayon de l'app sait retracer (ui/sketch_view.dart).
  if (code.startsWith('zk-')) {
    final svg = file.readAsStringSync();
    final tags = RegExp(r'<([a-z]+)').allMatches(svg).map((m) => m[1]).toSet()
      ..removeAll({'svg', 'g', 'path', 'circle', 'ellipse'});
    if (tags.isNotEmpty) fail(where, '$code.svg : formes que l\'app ne retrace pas : ${tags.join(', ')}');
    if (!svg.contains('viewBox="0 0 36 36"')) fail(where, '$code.svg : feuille de 36 × 36 attendue');
  }
}

void checkItems(String where, String act, List items, {String? vue}) {
  if (items.isEmpty) fail(where, 'items : au moins une question');
  for (final (i, raw) in items.indexed) {
    final it = Map<String, dynamic>.from(raw as Map);
    final w = '$where/items[$i]';
    if (it['texte'] is! String) fail(w, 'texte manquant');
    checkPhrase(w, it['texte'] as String? ?? '');
    if (act == 'syllabes') {
      if (it['image'] is! String) {
        fail(w, 'image manquante');
      } else {
        checkArt(w, it['image'] as String);
      }
      final syl = it['syllabes'] as List? ?? const [];
      if (syl.isEmpty || syl.length > 4) fail(w, 'syllabes : de 1 à 4');
    }
    if (sceneTargets.containsKey(act)) {
      // ADR 0101 : le squelette et les organes ont leurs propres parties.
      final targets = vue == null ? sceneTargets[act]! : insideTargets[vue] ?? const <String>{};
      if (!targets.contains(it['cible'])) fail(w, 'cible inconnue « ${it['cible']} »');
      if (it['explication'] is! String) fail(w, 'explication manquante');
    }
    if (act == 'probleme') {
      // Positions et solutions vérifiées par le moteur dans app/test/problems_test.dart.
      if (it['fen'] is! String) fail(w, 'fen manquante');
      if ((it['coups'] as List? ?? const []).isEmpty) fail(w, 'coups : au moins une solution');
      if (it['explication'] is! String) fail(w, 'explication manquante');
    }
    if (act == 'dessin') {
      // ADR 0038 : chaque sujet dit ce qu'on attend, et le modèle de dessins doit pouvoir le vérifier.
      for (final k in ['nom', 'cible', 'explication']) {
        if (it[k] is! String) fail(w, '$k manquant');
      }
      if (it['traits'] is! int) fail(w, 'traits : nombre minimum de traits');
    }
    if (act == 'quiz') {
      // ADR 0057 : chaque mauvaise réponse dit ce qu'elle montre.
      for (final k in ['nom', 'explication']) {
        if (it[k] is! String) fail(w, '$k manquant');
      }
      final traps = it['pieges'] as List? ?? const [];
      if (traps.length < 2) fail(w, 'au moins deux pièges');
      // ADR 0078 : image (assets/art) et figure dessinée par l'app, au-dessus de l'énoncé.
      if (it['image'] != null) {
        if (it['image'] is! String) {
          fail(w, 'image : un code de assets/art');
        } else {
          checkArt(w, it['image'] as String);
        }
      }
      if (it['figure'] != null) {
        final f = it['figure'];
        if (f is! Map || !figureTypes.contains(f['type'])) fail(w, 'figure : type inconnu « ${f is Map ? f['type'] : f} »');
        if (f is Map && f['type'] == 'corps') {
          final parts = insideTargets[f['vue'] ?? 'organes'];
          if (parts == null) fail(w, 'corps : vue inconnue « ${f['vue']} »');
          for (final n in f['montre'] as List? ?? const []) {
            if (parts != null && !parts.contains(n)) fail(w, 'corps : partie inconnue « $n »');
          }
        }
        if (f is Map && f['type'] == 'cellule' && !{'animale', 'vegetale', 'bacterie', 'deux'}.contains(f['sorte'])) {
          fail(w, 'cellule : sorte inconnue « ${f['sorte']} »');
        }
        if (f is Map && f['type'] == 'lune') {
          final phases = f['phases'] as List? ?? const [];
          if (phases.isEmpty) fail(w, 'lune : aucune phase');
          for (final ph in phases) {
            if (!moonPhases.contains(ph)) fail(w, 'lune : phase inconnue « $ph »');
          }
        }
        if (f is Map && f['type'] == 'carte' && !mapViews.contains(f['vue'] ?? 'monde')) fail(w, 'carte : vue inconnue « ${f['vue']} »');
      }
      for (final t in traps) {
        if (t is! Map || t['texte'] is! String || t['pourquoi'] is! String) fail(w, 'piège : texte et pourquoi');
      }
      final all = [it['nom'], for (final t in traps) if (t is Map) t['texte']];
      if (all.toSet().length != all.length) fail(w, 'deux fois la même réponse');
      continue;
    }
    if (act != 'choisir') continue;
    final pics = [it['bonne'], ...(it['autres'] as List? ?? const [])];
    if ((it['autres'] as List? ?? const []).length < 2) fail(w, 'au moins deux autres images');
    if (it['explication'] is! String) fail(w, 'explication manquante');
    for (final p in pics) {
      if (p is! List || p.length != 2) {
        fail(w, 'image : [code, nom]');
      } else {
        checkArt(w, p[0] as String);
      }
    }
    if (pics.whereType<List>().map((p) => p[0]).toSet().length != pics.length) fail(w, 'deux fois la même image');
  }
}

/// Bloc `en:` d'une compétence (ADR 0064) : mêmes phrases que le français, mêmes questions dans le même ordre, mêmes
/// images ; seules les variables connues. Un bloc partiel mélangerait les langues à l'écran.
void checkEnglish(String where, Map<String, dynamic> s) {
  final e = s['en'];
  if (e == null) return;
  if (e is! Map) return fail(where, 'en : un bloc');
  final en = Map<String, dynamic>.from(e);
  for (final k in en.keys) {
    if (!{'titre', 'idee', 'phrases', 'variantes', 'items', 'langue', 'mots'}.contains(k)) fail(where, 'en : champ inconnu « $k »');
  }
  if (en['titre'] is! String) fail(where, 'en : titre manquant');
  final fr = Map<String, dynamic>.from(s['phrases'] as Map);
  final ph = Map<String, dynamic>.from(en['phrases'] as Map? ?? const {});
  if (!ph.keys.toSet().containsAll(fr.keys) || !fr.keys.toSet().containsAll(ph.keys)) fail(where, 'en : mêmes phrases que le français');
  for (final p in ph.values) {
    checkPhrase('$where/en', '$p');
  }
  if (s['idee'] != null && en['idee'] is! String) fail(where, 'en : idee manquante');
  if (en['idee'] != null) checkPhrase('$where/en/idee', en['idee'] as String);
  if ((s['variantes'] as List?)?.length != (en['variantes'] as List?)?.length) fail(where, 'en : autant de variantes');
  final items = s['items'] as List? ?? const [];
  final eitems = en['items'] as List? ?? const [];
  if (items.length != eitems.length) fail(where, 'en : autant de questions (${items.length})');
  for (var i = 0; i < items.length && i < eitems.length; i++) {
    final a = Map<String, dynamic>.from(items[i] as Map), b = Map<String, dynamic>.from(eitems[i] as Map);
    if (!a.keys.toSet().containsAll(b.keys) || !b.keys.toSet().containsAll(a.keys)) fail(where, 'en : question ${i + 1}, mêmes champs');
    String art(Object? x) => x is List ? '${x[0]}' : '';
    if (art(a['bonne']) != art(b['bonne'])) fail(where, 'en : question ${i + 1}, même image');
    if (a['image'] != b['image'] || a['fen'] != b['fen'] || '${a['coups']}' != '${b['coups']}') fail(where, 'en : question ${i + 1}, même image ou position');
    String fig(Object? x) => x is Map ? '${x['type']} ${x['vue'] ?? ''} ${x['montre'] ?? ''}' : '';
    if (fig(a['figure']) != fig(b['figure'])) fail(where, 'en : question ${i + 1}, même figure');
  }
}

/// Types de figure connus de `lib/activities/figure.dart` (QuizFigure.types).
const figureTypes = {
  'triangle', 'thales', 'rectangle', 'rectangles', 'cercle', 'droite', 'angle', 'repere', 'barres', 'allumettes', 'relief', 'cases',
  'grille', 'tableau', 'bande', 'carreaux', 'echiquier', 'perles', 'carte', 'corps', 'cellule', 'lune',
};

/// Phases connues du type `lune` (ADR 0121), dans l'ordre de la lunaison.
const moonPhases = [
  'nouvelle', 'premier-croissant', 'premier-quartier', 'gibbeuse-croissante', 'pleine', 'gibbeuse-decroissante',
  'dernier-quartier', 'dernier-croissant',
];

/// Vues de `lib/activities/carte.dart` (MapFigure.views).
const mapViews = {'monde', 'madagascar', 'france', 'europe', 'caraibes', 'ocean-indien', 'suez', 'ormuz', 'asie-sud-est'};

final errors = <String>[];
void fail(String where, String msg) => errors.add('$where : $msg');

dynamic plain(dynamic y) => y is YamlMap
    ? {for (final e in y.entries) e.key.toString(): plain(e.value)}
    : y is YamlList
        ? [for (final v in y) plain(v)]
        : y;

Map<String, dynamic> load(File f) => Map<String, dynamic>.from(plain(loadYaml(f.readAsStringSync())) as Map);

void checkPhrase(String where, String text) {
  for (final m in placeholder.allMatches(text)) {
    if (!allowedPlaceholders.contains(m[1])) fail(where, 'variable inconnue {${m[1]}}');
  }
}

Map<String, dynamic> buildTheme(Directory dir) {
  final theme = load(File('${dir.path}/_theme.yaml'));
  final id = theme['id'] as String;
  for (final k in ['nom', 'icone']) {
    if (theme[k] is! String) fail('$id/_theme.yaml', 'champ « $k » manquant');
  }
  checkArt('$id/_theme.yaml', theme['icone'] as String? ?? '');
  // Animation de méthode (ADR 0033) : 2 à 4 scènes, texte court, images existantes.
  final intro = theme['intro'] as List? ?? const [];
  if (intro.length < 2 || intro.length > 4) fail('$id/_theme.yaml', 'intro : de 2 à 4 scènes');
  for (final sc in intro) {
    final m = Map<String, dynamic>.from(sc as Map);
    if (m['texte'] is! String || (m['texte'] as String).length > 90) fail('$id/_theme.yaml', 'intro : texte de 90 caractères au plus');
    for (final img in m['images'] as List? ?? const []) {
      checkArt('$id/_theme.yaml', img as String);
    }
  }
  final sources = Map<String, dynamic>.from(theme['sources'] as Map);
  final skills = <String, Map<String, dynamic>>{};
  for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.yaml') && !f.path.endsWith('_theme.yaml'))) {
    final s = load(f);
    final where = f.path.split('/').last;
    for (final k in ['id', 'titre', 'niveau', 'prerequis', 'programme', 'activite', 'parametres', 'phrases']) {
      if (!s.containsKey(k)) fail(where, 'champ « $k » manquant');
    }
    if (errors.isNotEmpty) continue;
    if ('${s['id']}.yaml' != where) fail(where, 'le nom du fichier doit être l’id');
    final act = s['activite'];
    final params = Map<String, dynamic>.from(s['parametres'] as Map);
    if (!activities.containsKey(act)) {
      fail(where, 'activité inconnue « $act »');
    } else {
      final missing = activities[act]!.difference(params.keys.toSet());
      if (missing.isNotEmpty) fail(where, 'paramètres manquants : ${missing.join(', ')}');
      if (act == 'corps' && params['vue'] != null && !insideTargets.containsKey(params['vue'])) {
        fail(where, 'corps : vue ${insideTargets.keys.join('|')}');
      }
      if (withItems.contains(act)) checkItems(where, act as String, s['items'] as List? ?? const [], vue: (s['parametres'] as Map?)?['vue'] as String?);
      if (act == 'ecouter' && (!dimensions.contains(params['dimension']) || (params['mots'] as List?)?.length != 2)) {
        fail(where, 'ecouter : dimension ${dimensions.join('|')} et deux mots');
      }
      if (act == 'lettre') {
        if (!letterModes.contains(params['mode'])) fail(where, 'lettre : mode ${letterModes.join('|')}');
        if (params['mode'] == 'initiale') {
          for (final it in s['items'] as List? ?? const []) {
            final m = Map<String, dynamic>.from(it as Map);
            if (m['lettre'] is! String || m['image'] is! String) fail(where, 'initiale : texte, image et lettre');
            if (m['image'] is String) checkArt(where, m['image'] as String);
          }
          if ((s['items'] as List? ?? const []).length < 4) fail(where, 'initiale : au moins 4 mots');
        }
      }
      if (act == 'solide') {
        final l = List<String>.from(params['solides'] as List);
        if (l.length < 3 || !solidIds.containsAll(l)) fail(where, 'solide : au moins trois parmi ${solidIds.join('|')}');
      }
      if (act == 'echecs') {
        if (!pieces.contains(params['piece'])) fail(where, 'echecs : pièce ${pieces.join('|')}');
        final mode = params['mode'] ?? 'etoiles';
        if (!chessModes.contains(mode)) fail(where, 'echecs : mode ${chessModes.join('|')}');
        if (mode == 'mat' && !{'r', 'q'}.contains(params['piece'])) fail(where, 'echecs : mat avec r ou q seulement');
        if (mode == 'echec' && {'k', 'p'}.contains(params['piece'])) fail(where, 'echecs : échec avec r, b, q ou n');
      }
      if (act == 'piano') {
        if (!pianoModes.contains(params['mode'])) fail(where, 'piano : mode ${pianoModes.join('|')}');
        final cibles = params['cibles'] as List? ?? const [];
        if (cibles.isEmpty) fail(where, 'piano : au moins une cible');
        for (final c in cibles) {
          final ok = params['mode'] == 'rythme'
              ? rhythmOk('$c')
              : params['mode'] == 'air'
              ? RegExp('^(${pianoMelodies.join('|')})(:[12])?(@(do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\\d)?\$').hasMatch('$c')
              // ADR 0116 : une nuance (p, f, <, >), puis la phrase facultative.
              : params['mode'] == 'nuance'
              ? RegExp(r'^[pf<>]( (do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\d)*$').hasMatch('$c')
              // ADR 0117 : « mi4. » = note piquée ; au moins une note piquée et une tenue, pour comparer.
              : params['mode'] == 'staccato'
              ? '$c'.split(' ').every((n) => RegExp(r'^(do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\d\.?$').hasMatch(n)) &&
                  '$c'.contains('.') && '$c'.split(' ').any((n) => !n.endsWith('.'))
              // ADR 0118 : « (do4 ré4 mi4) » = notes liées (au moins une liaison, des notes de hauteurs différentes).
              : params['mode'] == 'legato'
              ? legatoOk('$c')
              : params['mode'] == 'accord'
              // ADR 0091 : « do3+do4 mi4:2 » — notes d'un moment liées par +, durée facultative après :.
              ? '$c'.split(' ').every((st) => RegExp(r'^(do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\d(\+(do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\d)*(:(0\.5|1|2|3|4))?$').hasMatch(st))
              : '$c'.split(' ').every((n) => RegExp(params['mode'] == 'suite'
                  // ADR 0092 : un doigt facultatif après « / » (« do4/1 »).
                  ? r'^(do|ré|re|mi|fa|sol|la|si)([#♯b♭]?)(-?\d)(/[1-5])?$'
                  : r'^(do|ré|re|mi|fa|sol|la|si)([#♯b♭]?)(-?\d)$').hasMatch(n));
          if (!ok) fail(where, 'piano : cible « $c » (notes comme do4 ré4, ou un air connu)');
        }
      }
      if (act == 'motif' && !RegExp(r'^(AB|ABB|AAB|ABC|AB\+)$').hasMatch('${params['base']}')) {
        fail(where, 'motif : base AB, ABB, AAB, ABC ou AB+ (évolutif)');
      }
    }
    final prog = Map<String, dynamic>.from(s['programme'] as Map);
    if (!sources.containsKey(prog['source'])) fail(where, 'source de programme inconnue « ${prog['source']} »');
    final phrases = Map<String, dynamic>.from(s['phrases'] as Map);
    final missing = requiredPhrases.difference(phrases.keys.toSet());
    if (missing.isNotEmpty) fail(where, 'phrases manquantes : ${missing.join(', ')}');
    phrases.forEach((k, v) => checkPhrase('$where/$k', v as String));
    // Autres énoncés de la même question (ADR 0030) : facultatifs, au plus 6.
    final variantes = s['variantes'];
    if (variantes != null) {
      if (variantes is! List || variantes.length > 6 || variantes.any((v) => v is! String)) {
        fail(where, 'variantes : une liste de 6 phrases au plus');
      } else {
        for (final (i, v) in variantes.indexed) {
          checkPhrase('$where/variantes[$i]', v as String);
        }
      }
    }
    // Idée de la découverte guidée (ADR 0029) : facultative, 2–3 phrases courtes.
    if (s.containsKey('idee')) {
      final idee = s['idee'];
      if (idee is! String || idee.length > 220) fail(where, 'idee : une chaîne de 220 caractères au plus');
      checkPhrase('$where/idee', idee as String? ?? '');
    }
    // Dessins de l'app tracés pendant le cours (ADR 0127) : une à trois images de assets/art, avec une idée à dire.
    if (s.containsKey('dessin')) {
      final d = s['dessin'];
      if (d is! List || d.isEmpty || d.length > 3 || d.any((c) => c is! String)) {
        fail(where, 'dessin : une à trois images');
      } else {
        for (final c in d) {
          checkArt(where, c as String);
        }
        if (s['idee'] == null) fail(where, 'dessin : il faut une « idee » à dire pendant le tracé');
      }
    }
    // Tracé rejoué (ADR 0126) : `<id>.trace.json` à côté de la leçon, léger, vérifié ici, puis rangé dans la leçon.
    final traceFile = File(f.path.replaceAll(RegExp(r'\.yaml$'), '.trace.json'));
    if (traceFile.existsSync()) {
      final text = traceFile.readAsStringSync();
      if (text.length > traceMaxBytes) fail(where, 'tracé : ${text.length} octets, $traceMaxBytes au plus');
      try {
        final j = Map<String, dynamic>.from(jsonDecode(text) as Map);
        Trace.fromJson(j);
        s['trace'] = j;
      } on FormatException catch (e) {
        fail(where, e.message);
      }
    }
    checkEnglish(where, s);
    skills[s['id'] as String] = s;
  }
  final order = List<String>.from(theme['ordre'] as List);
  if (order.toSet().length != order.length || !order.toSet().containsAll(skills.keys) || !skills.keys.toSet().containsAll(order)) {
    fail('$id/_theme.yaml', '« ordre » doit lister chaque compétence une fois');
  }
  // Prérequis existants et placés avant (donc pas de cycle).
  for (final (i, sid) in order.indexed) {
    for (final p in List<String>.from(skills[sid]?['prerequis'] as List? ?? const [])) {
      if (!skills.containsKey(p)) fail('$sid.yaml', 'prérequis inconnu « $p »');
      if (order.indexOf(p) >= i) fail('$sid.yaml', 'le prérequis « $p » doit venir avant dans « ordre »');
    }
  }
  return {
    'schema': schemaVersion,
    'id': id,
    'titre': theme['titre'],
    'nom': theme['nom'],
    // Noms selon la tranche d'âge (ADR 0066) : « Lire et écrire » pour les petits, « Français » pour les grands.
    if (theme['noms'] != null) 'noms': theme['noms'],
    'icone': theme['icone'],
    'intro': intro,
    'ages': theme['ages'],
    if (theme['en'] != null) 'en': theme['en'],
    'sources': sources,
    // Domaine pour tous les âges (dessin libre) : jamais caché par le plancher de classe (ADR 0065).
    if (theme['sans_age'] == true) 'sans_age': true,
    // Domaine que l'école n'enseigne pas (ADR 0069) : l'âge ne dit pas ce que l'enfant sait déjà ; on part de l'entrée de sa
    // tranche d'âge (`entree`), sans rien tenir pour acquis au-dessus.
    if (theme['hors_ecole'] == true) 'hors_ecole': true,
    if (theme['entree'] != null) 'entree': theme['entree'],
    'competences': [for (final sid in order) if (skills[sid] != null) skills[sid]],
  };
}

/// Univers (ADR 0014) : genre connu, deux objets [singulier, pluriel, m/f], contenant, intro et histoire présents.
void checkUniverses(Map<String, dynamic> u) {
  final all = Map<String, dynamic>.from(u['univers'] as Map);
  // ADR 0066 : trois tranches d'âge ; les petits ont 3 mondes par genre (ADR 0014), les autres 3 mondes mixtes.
  for (final g in ['garcon', 'fille']) {
    if (all.values.where((v) => (v as Map)['tranche'] == 'petits' && v['genre'] == g).length != 3) fail('univers.yaml', '3 univers de petits attendus pour « $g »');
  }
  for (final t in ['moyens', 'grands']) {
    if (all.values.where((v) => (v as Map)['tranche'] == t && v['genre'] == 'mixte').length != 3) fail('univers.yaml', '3 univers mixtes attendus pour « $t »');
  }
  all.forEach((id, v) {
    if (!{'petits', 'moyens', 'grands'}.contains((v as Map)['tranche'])) fail('univers.yaml/$id', 'tranche : petits, moyens ou grands');
    if (!{'garcon', 'fille', 'mixte'}.contains(v['genre'])) fail('univers.yaml/$id', 'genre : garcon, fille ou mixte');
  });
  all.forEach((id, v) {
    final m = Map<String, dynamic>.from(v as Map);
    for (final k in ['genre', 'prenom', 'nom', 'mascotte', 'objets', 'contenant', 'intro']) {
      if (!m.containsKey(k)) fail('univers.yaml/$id', 'champ « $k » manquant');
    }
    final story = m['histoire'] as List? ?? const [];
    if (story.length < 6) fail('univers.yaml/$id', 'histoire : au moins 6 épisodes');
    for (final e in story) {
      if ((e as String).length > 70) fail('univers.yaml/$id', 'épisode trop long (> 70 car.) : $e');
    }
    final objs = m['objets'] as List? ?? const [];
    if (objs.length != 2 || objs.any((o) => (o as List).length != 3 || !['m', 'f'].contains(o[2]))) {
      fail('univers.yaml/$id', 'objets : deux entrées [singulier, pluriel, m|f]');
    }
  });
}

void main(List<String> args) {
  final check = args.contains('--check');
  final root = Directory('../content');
  final outputs = <String, String>{};
  final voice = <String>['id;texte'];
  const json = JsonEncoder.withIndent('  ');

  final commun = load(File('${root.path}/commun.yaml'));
  outputs['assets/content/commun.json'] = '${json.convert(commun)}\n';
  final univers = load(File('${root.path}/univers.yaml'));
  checkUniverses(univers);
  outputs['assets/content/univers.json'] = '${json.convert(univers)}\n';
  (univers['univers'] as Map).forEach((id, u) {
    voice.add('univers.$id.intro;${(u as Map)['intro']}');
    final story = u['histoire'] as List;
    for (var i = 0; i < story.length; i++) {
      voice.add('univers.$id.histoire.$i;${story[i]}');
    }
  });
  final cp = Map<String, dynamic>.from(commun['phrases'] as Map);
  cp.forEach((k, v) {
    if (v is List) {
      for (final (i, t) in v.indexed) {
        voice.add('commun.$k.$i;$t');
      }
    } else {
      voice.add('commun.$k;$v');
    }
  });

  // Domaines : l'ordre de domaines.yaml ; chaque dossier doit y être, et inversement (ADR 0018).
  final domains = load(File('${root.path}/domaines.yaml'));
  final order = List<String>.from(domains['ordre'] as List);
  // Un domaine = un dossier avec un _theme.yaml (content/videos/ n'en est pas un : liste des chaînes, ADR 0068).
  final dirs = {
    for (final d in root.listSync().whereType<Directory>())
      if (File('${d.path}/_theme.yaml').existsSync()) d.path.split('/').last: d,
  };
  if (order.toSet().length != order.length || !order.toSet().containsAll(dirs.keys) || !dirs.keys.toSet().containsAll(order)) {
    fail('domaines.yaml', '« ordre » doit lister chaque dossier de content/ une fois');
  }
  outputs['assets/content/domaines.json'] = '${json.convert(domains)}\n';
  for (final name in order.where(dirs.containsKey)) {
    final theme = buildTheme(dirs[name]!);
    if (theme['id'] != name) fail('$name/_theme.yaml', 'l’id doit être le nom du dossier');
    outputs['assets/content/${theme['id']}.json'] = '${json.convert(theme)}\n';
    for (final (i, sc) in (theme['intro'] as List).indexed) {
      voice.add('${theme['id']}.intro.$i;${sc['texte']}');
    }
    for (final s in theme['competences'] as List) {
      (s['phrases'] as Map).forEach((k, v) => voice.add('${s['id']}.$k;$v'));
      if (s['idee'] != null) voice.add('${s['id']}.idee;${s['idee']}');
      for (final (i, v) in (s['variantes'] as List? ?? const []).indexed) {
        voice.add('${s['id']}.variantes.$i;$v');
      }
      for (final (i, it) in (s['items'] as List? ?? const []).indexed) {
        voice.add('${s['id']}.items.$i;${it['texte']}');
        if (it['explication'] != null) voice.add('${s['id']}.items.$i.explication;${it['explication']}');
      }
    }
  }
  // Une ligne par phrase : les retours à la ligne (programmes affichés ligne à ligne) deviennent « / ».
  outputs['../docs/voix/script.csv'] = '${voice.map((l) => l.replaceAll('\n', ' / ')).join('\n')}\n';

  if (errors.isNotEmpty) {
    stderr.writeln('Contenu invalide :\n${errors.map((e) => '  - $e').join('\n')}');
    exit(1);
  }
  var stale = false;
  outputs.forEach((path, text) {
    final f = File(path);
    if (check) {
      if (!f.existsSync() || f.readAsStringSync() != text) {
        stderr.writeln('À régénérer : $path');
        stale = true;
      }
    } else {
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(text);
      stdout.writeln('écrit $path');
    }
  });
  if (stale) exit(1);
}

/// Une cible de rythme valide. ADR 0097 et 0108 : « s0.5 » demi-soupir, « s1 » soupir, « s2 » demi-pause, « s4 » pause, jamais en premier ni en dernier (pas
/// d'écart à mesurer). ADR 0098 : un chiffrage facultatif en tête (2/4, 3/4, 4/4) et « | » entre les mesures ; chaque
/// mesure, silences compris, remplit exactement le chiffrage, et il y en a au moins deux ; pas de silence en début de
/// mesure.
bool rhythmOk(String c) {
  var t = c.split(' ');
  final meter = const {'2/4', '3/4', '4/4'}.contains(t.first) ? int.parse(t.first[0]) : null;
  if (meter != null) t = t.sublist(1);
  const figures = {'0.5', '1', '1.5', '2', '3', '4'};
  if (t.isEmpty ||
      !t.every((d) => {'t', ...figures, for (final f in figures) '$f~', 's0.5', 's1', 's2', 's4', '|'}.contains(d))) {
    return false;
  }
  // Une liaison (ADR 0115) va vers une note (pas un silence, pas un triolet), une barre au plus entre les deux.
  for (var i = 0; i < t.length; i++) {
    if (!t[i].endsWith('~')) continue;
    final next = i + 1 < t.length && t[i + 1] == '|' ? i + 2 : i + 1;
    if (next >= t.length || !figures.contains(t[next].replaceAll('~', ''))) return false;
  }
  t = [for (final d in t) d.replaceAll('~', '')];
  if (const {'s', '|'}.contains(t.first[0]) || const {'s', '|'}.contains(t.last[0])) return false;
  if (!t.contains('|')) return meter == null;
  // Un silence en début de mesure se dessinerait avant la barre (il suit la note d'avant) : refusé, sauf la pause d'une
  // mesure entière, seule entre deux barres (« | s4 | », ADR 0111), jamais deux de suite.
  final j = t.join(' ').replaceAll('| s4 |', '| M |');
  if (meter == null || j.contains('| |') || j.contains('| s') || j.contains('M | M')) return false;
  final bars = <double>[0];
  for (final d in j.split(' ')) {
    d == '|' ? bars.add(0) : bars.last += d == 'M' ? meter : d == 't' ? 1 : double.parse(d.startsWith('s') ? d.substring(1) : d);
  }
  return bars.length >= 2 && bars.every((b) => b == meter);
}

/// Une cible de legato (ADR 0118) : des notes, des liaisons « ( … ) » d'au moins deux notes, jamais imbriquées, sans
/// point à l'intérieur ; deux notes liées de même hauteur seraient une liaison de prolongation, pas d'expression.
bool legatoOk(String c) {
  var open = false, inside = <String>[], slurs = 0;
  for (var n in c.split(' ')) {
    if (n.startsWith('(')) {
      if (open) return false;
      open = true;
      inside = [];
      n = n.substring(1);
    }
    final close = n.endsWith(')');
    if (close) n = n.substring(0, n.length - 1);
    if (!RegExp(r'^(do|ré|re|mi|fa|sol|la|si)[#♯b♭]?-?\d\.?$').hasMatch(n)) return false;
    if (open) {
      if (n.endsWith('.')) return false;
      if (inside.isNotEmpty && inside.last == n) return false;
      inside.add(n);
    }
    if (close) {
      if (!open || inside.length < 2) return false;
      open = false;
      slurs++;
    }
  }
  return !open && slurs > 0;
}
