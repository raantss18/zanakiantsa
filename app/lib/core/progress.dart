/// État dérivé du journal : maîtrise, cartes de révision, prochaine séance, fil rouge.
library;

import 'dart:math';

import 'events.dart';
import 'leitner.dart';
import 'mastery.dart';

/// Ce que le moteur a besoin de savoir d'une compétence.
class SkillRef {
  const SkillRef(this.id, this.prerequisites, {this.level = 0});
  final String id;
  final List<String> prerequisites;

  /// Rang du niveau scolaire : sa place dans [schoolLevels].
  final int level;
}

/// Les classes, de la moyenne section à l'après-lycée (ADR 0057). Il n'y a pas d'âge maximum : la dernière vaut pour tous
/// ceux qui ont passé le lycée.
const schoolLevels = ['MS', 'GS', 'CP', 'CE1', 'CE2', 'CM1', 'CM2', '6e', '5e', '4e', '3e', '2de', '1re', 'Terminale', 'Après le lycée'];

/// Rang d'un niveau du contenu (« MS », « GS », « CP »…).
int levelRank(String level) => level == 'PS' ? 0 : max(0, schoolLevels.indexOf(level));

/// La classe habituelle à un âge : 5 ans, GS ; 6 ans, CP ; 11 ans, 6e…
int classForAge(int age) => (age - 4).clamp(0, schoolLevels.length - 1);

/// Point de départ d'une classe (ADR 0034, 0057) : on commence au niveau juste en dessous, et les niveaux plus bas sont
/// tenus pour acquis (on ne les impose pas, ils restent jouables).
int startLevelForClass(int classe) => max(0, classe - 1);

int startLevelForAge(int age) => startLevelForClass(classForAge(age));

/// Plancher d'une classe (ADR 0081, demande d'Antsa du 2026-11-29 : « pour la classe de CM1, à partir d'une classe
/// antérieure ») : une notion à deux classes ou plus sous celle de l'enfant n'est plus jamais proposée — ni en diagnostic, ni
/// en révision, ni en entraînement, ni au défi. Elle est tenue pour acquise. Un CM1 voit le CE2 et le CM1.
int floorForClass(int classe) => max(0, classe - 1);

/// Plafond de départ d'une classe (ADR 0081) : sa classe. Au-dessus, les classes s'ouvrent une à une, quand tout ce qui
/// est en dessous est acquis dans le domaine (« si l'enfant est avancé, ça se débloque au fur et à mesure »), sans limite.
int ceilingForClass(int classe) => classe;

/// Le point de départ dans un domaine : jamais au-delà de ce que ce domaine propose de plus avancé. Sans cela, pour un
/// grand, toutes ses compétences compteraient comme acquises et il n'y aurait plus rien à y apprendre.
int startLevelIn(List<SkillRef> skills, int start) => skills.isEmpty ? start : min(start, skills.map((s) => s.level).reduce(max));

/// Plancher et point de départ d'un domaine pour un enfant (ADR 0065, 0069).
/// - Domaine scolaire : plancher deux classes sous la sienne, départ juste sous sa classe ; ce qui est plus bas est tenu
///   pour acquis, parce que l'école l'a enseigné.
/// - Domaine pour tous les âges (`sans_age`, le dessin) : rien n'est caché.
/// - Domaine « hors école » (`hors_ecole` : le code, les échecs) : l'âge ne dit pas ce que l'enfant sait. On part de
///   l'entrée prévue pour sa tranche d'âge ([entry], le début du domaine sinon), et rien au-dessus n'est tenu pour acquis :
///   pas de diagnostic sur une notion jamais apprise, le cours d'abord. « Je sais déjà » saute ce qu'il connaît.
({int floor, int start, int ceiling}) domainLevels(List<SkillRef> skills, int classe,
    {bool ageless = false, bool outOfSchool = false, int? entry}) {
  if (outOfSchool) {
    final first = skills.isEmpty ? 0 : skills.map((s) => s.level).reduce(min);
    final e = max(entry ?? first, first);
    return (floor: e, start: e, ceiling: max(e, ceilingForClass(classe)));
  }
  if (ageless) return (floor: 0, start: startLevelIn(skills, startLevelForClass(classe)), ceiling: schoolLevels.length);
  return (floor: floorForClass(classe), start: startLevelIn(skills, startLevelForClass(classe)), ceiling: ceilingForClass(classe));
}

/// Questions par séance (⚠ choix produit : vise ≈ 10–15 min, à mesurer).
const questionsPerSession = 8;

/// Test de départ (ADR 0045) : questions par compétence, et compétences testées au plus d'une fois.
const placementPerSkill = 2, placementSkills = 6;

class Progress {
  Progress(this.skills, List<Answer> journal,
      {this.sessionsDone = 0, this.startLevel = 0, this.floor = 0, int ceiling = 99, this.placed = const {}})
      : _baseCeiling = ceiling {
    for (final a in journal) {
      _bySkill.putIfAbsent(a.skill, () => []).add(a);
    }
  }

  /// Compétences dans l'ordre du thème.
  final List<SkillRef> skills;

  /// Séances terminées : position sur le fil rouge, qui ne recule jamais.
  final int sessionsDone;

  /// Niveau de départ de l'enfant : les compétences plus basses comptent comme acquises.
  final int startLevel;

  /// Plancher : les compétences plus basses ne sont plus proposées (voir [floorForClass]).
  final int floor;

  int _level(String id) => skills.firstWhere((s) => s.id == id, orElse: () => SkillRef(id, const [], level: 99)).level;

  final int _baseCeiling;

  /// Plafond (ADR 0081) : sa classe au départ ([ceilingForClass]), puis une classe de plus chaque fois que tout ce qui est
  /// en dessous est acquis dans ce domaine. Les compétences plus hautes ne sont pas proposées ; seule la classe juste
  /// au-dessus se montre, fermée, pour qu'il voie ce qui l'attend.
  late final int ceiling = _climb();

  int _climb() {
    var c = _baseCeiling;
    while (skills.any((s) => s.level > c) && skills.where((s) => s.level <= c).every((s) => mastered(s.id))) {
      c = skills.where((s) => s.level > c).map((s) => s.level).reduce(min);
    }
    return c;
  }

  /// Montrée dans la liste des leçons : sa fenêtre, plus la classe suivante, fermée.
  bool visible(String id) {
    if (belowFloor(id)) return false;
    final above = [for (final s in skills) if (s.level > ceiling) s.level];
    return _level(id) <= ceiling || (above.isNotEmpty && _level(id) == above.reduce(min));
  }

  /// Trop facile pour la classe de l'enfant : jamais proposée.
  bool belowFloor(String id) => _level(id) < floor;

  /// Trop loin au-dessus de sa classe : ni montrée, ni proposée.
  bool aboveCeiling(String id) => _level(id) > ceiling;

  /// Dans la fenêtre de sa classe (la classe d'en dessous, la sienne, et ce qu'il a ouvert au-dessus).
  bool inRange(String id) => !belowFloor(id) && !aboveCeiling(id);

  /// Les prérequis à vérifier au diagnostic : ceux qui ne sont pas sous le plancher.
  List<String> checkable(List<String> prerequisites) => [for (final p in prerequisites) if (!belowFloor(p)) p];

  bool skipped(String id) => skills.firstWhere((s) => s.id == id, orElse: () => SkillRef(id, const [], level: 99)).level < startLevel;
  final Map<String, List<Answer>> _bySkill = {};

  List<Answer> answersOf(String id) => _bySkill[id] ?? const [];

  bool mastered(String id) => skipped(id) || earned(id);

  /// Compétences réussies au test de départ (ADR 0045).
  final Set<String> placed;

  /// Maîtrisée par l'enfant lui-même (pas seulement tenue pour acquise à cause de son âge). Réussie au test de
  /// départ : acquise, jusqu'à ce que l'enfant ait assez répondu pour que la règle habituelle décide seule.
  bool earned(String id) {
    final a = answersOf(id);
    return isMastered(a) || (placed.contains(id) && a.length < masteryWindow);
  }

  /// Test de départ : les compétences pas encore acquises, dans l'ordre du domaine (sans attendre qu'elles soient
  /// ouvertes : c'est le test qui le dira), [placementPerSkill] questions chacune. null s'il n'y a pas au moins deux
  /// compétences à tester (sauter ne servirait à rien).
  List<String>? placementPlan() {
    final todo = [for (final s in skills) if (!mastered(s.id) && !aboveCeiling(s.id)) s.id].take(placementSkills).toList();
    if (todo.length < 2) return null;
    return [for (final id in todo) for (var i = 0; i < placementPerSkill; i++) id];
  }

  ReviewCard? card(String id) => cardFrom(answersOf(id), isMastered);

  bool unlocked(SkillRef s) => s.prerequisites.every(mastered);

  /// Les révisions dues de ce domaine, avec leur échéance, les plus anciennes d'abord. Jamais sous le plancher.
  List<(String, DateTime)> due(DateTime now) {
    final due = <(String, DateTime)>[];
    for (final s in skills) {
      final c = card(s.id);
      if (c != null && isDue(c, now) && !belowFloor(s.id)) due.add((s.id, c.due));
    }
    return due..sort((a, b) => a.$2.compareTo(b.$2));
  }

  /// Ce que le défi peut poser (ADR 0042) : ce que l'enfant a acquis, et le niveau juste en dessous de sa classe.
  List<String> get challengePool =>
      [for (final s in skills) if (!belowFloor(s.id) && (earned(s.id) || (skipped(s.id) && s.level == startLevel - 1))) s.id];

  /// Révisions dues (les plus anciennes d'abord), puis la première compétence ouverte non maîtrisée.
  List<String> plan(DateTime now) {
    final out = [for (final d in due(now)) d.$1];
    final next = skills.where((s) => s.id == newSkill).firstOrNull;
    // Une révision = une question ; le reste de la séance va à la compétence nouvelle.
    final reviews = out.take(questionsPerSession ~/ 2).toList();
    final r = Random(now.millisecondsSinceEpoch);
    if (next == null) {
      if (reviews.isNotEmpty) return reviews;
      // Tout est acquis : de l'entraînement varié sur tout le domaine (plus jamais la même suite fixe, ADR 0030).
      final pool = [for (final s in skills) if (inRange(s.id)) s.id];
      final from = pool.isEmpty ? [for (final s in skills) if (!aboveCeiling(s.id)) s.id] : pool;
      return [for (var i = 0; i < questionsPerSession; i++) from[r.nextInt(from.length)]];
    }
    // Entrelacé (ADR 0037) : une question sur trois revient sur une compétence déjà acquise, au lieu de huit fois la
    // même d'affilée (Rohrer & Taylor 2007 : mélanger les types de problèmes améliore l'apprentissage).
    return [...reviews, for (var i = reviews.length; i < questionsPerSession; i++) (i % 3 == 2 ? practice(r, not: next.id) : null) ?? next.id];
  }

  /// Défi (ADR 0042) : [n] questions mêlées de tout ce que l'enfant a acquis (et du niveau juste en dessous de son
  /// âge), chaque compétence une fois par tour, dans le désordre. null : rien d'acquis encore, pas de défi.
  List<String>? challengePlan(Random r, {int n = 10}) {
    final pool = challengePool;
    if (pool.isEmpty) return null;
    final out = <String>[];
    while (out.length < n) {
      out.addAll([...pool]..shuffle(r));
    }
    return out.take(n).toList();
  }

  /// La compétence à apprendre en ce moment : la première ouverte et pas encore acquise.
  String? get newSkill => skills.where((s) => !mastered(s.id) && !aboveCeiling(s.id) && unlocked(s)).firstOrNull?.id;

  /// Une compétence que l'enfant a lui-même acquise, au hasard, autre que [not] ; null s'il n'y en a pas. Pas celles
  /// tenues pour acquises à cause de l'âge : trop faciles, elles ennuieraient.
  String? practice(Random r, {String? not}) {
    final pool = [for (final s in skills) if (s.id != not && earned(s.id) && !belowFloor(s.id)) s.id];
    return pool.isEmpty ? null : pool[r.nextInt(pool.length)];
  }

  /// Leçon choisie par l'enfant dans « Tout explorer » (ADR 0065) : les questions de cette leçon, une sur trois revenant sur
  /// une compétence déjà acquise (entrelacé, ADR 0037).
  List<String> focusPlan(String id, Random r) =>
      [for (var i = 0; i < questionsPerSession; i++) (i % 3 == 2 ? practice(r, not: id) : null) ?? id];

  /// Peut-on choisir cette leçon ? Dans sa fenêtre, oui : sa classe et celle d'en dessous, puis chaque classe au-dessus
  /// une fois tout ce qui est en dessous acquis dans ce domaine ([ceiling], ADR 0081).
  bool choosable(String id, int classe) => inRange(id);

  /// Après une question restée difficile (pas trouvée, ou trouvée au troisième essai) : une question proche de la même
  /// notion revient deux questions plus loin (ADR 0071), le temps de penser à autre chose puis d'essayer ce qu'on vient de
  /// comprendre. Le plan s'allonge d'une question ; la séance appelle cela une seule fois par notion.
  static List<String> withRetry(List<String> plan, int index, String id) {
    final at = index + 3 > plan.length ? plan.length : index + 3;
    return [...plan.take(at), id, ...plan.skip(at)];
  }

  /// En cours de séance (ADR 0037) : la suite du plan à partir de [index], une fois la réponse enregistrée. Si
  /// [target] vient d'être acquise, ses questions restantes passent à la compétence suivante (ou à de l'entraînement) :
  /// on ne fait pas répéter ce qui est su.
  List<String> adapt(List<String> plan, int index, String target, Random r) {
    if (!earned(target)) return plan;
    final next = newSkill;
    return [
      for (final (i, id) in plan.indexed)
        i >= index && id == target ? (next ?? practice(r, not: target) ?? target) : id,
    ];
  }
}
