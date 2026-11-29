/// Univers visuels (ADR 0014, docs/design.md) : couleurs, dessins Twemoji (CC BY 4.0), mots venus du contenu.
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/l10n.dart';

/// Un dessin Twemoji embarqué (`assets/art/<code>.svg`).
class Art extends StatelessWidget {
  const Art(this.code, {super.key, this.size = 48, this.label, this.opacity = 1});
  final String code;
  final double size;
  final String? label;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final img = SvgPicture.asset('assets/art/$code.svg', width: size, height: size);
    return Semantics(
      label: label,
      excludeSemantics: label == null,
      child: opacity < 1 ? Opacity(opacity: opacity, child: img) : img,
    );
  }
}

/// Le même dessin en image (pour Flame), rendu à [px] pixels.
Future<ui.Image> artImage(String code, int px) async {
  final info = await vg.loadPicture(SvgAssetLoader('assets/art/$code.svg'), null);
  final rec = ui.PictureRecorder();
  Canvas(rec)
    ..scale(px / info.size.width, px / info.size.height)
    ..drawPicture(info.picture);
  final img = await rec.endRecording().toImage(px, px);
  info.picture.dispose();
  return img;
}

/// Un nom avec son genre, pour accorder les phrases.
class Noun {
  const Noun(this.singular, this.plural, this.feminine);
  final String singular, plural;
  final bool feminine;
}

/// Mouvement de la scène de réussite d'un monde.
enum Motion {
  /// Traverse l'écran de gauche à droite (voiture qui passe la ligne d'arrivée).
  cross,

  /// Monte du bas vers le haut (fusée qui décolle).
  rise,

  /// Tourne et grandit au centre (engrenage qui se met en marche, robe qui virevolte).
  spin,

  /// Vole en vague de gauche à droite (fée).
  fly,

  /// Tombe d'en haut et rebondit au centre (couronne posée).
  drop,
}

/// Scène de réussite propre à un monde : un héros qui bouge, et des éclats qui jaillissent du centre.
class Scene {
  const Scene(this.hero, this.motion, this.burst);
  final String hero;
  final Motion motion;
  final List<String> burst;
}

/// Tranche d'âge (ADR 0066, revue par l'ADR 0090, demande d'Antsa du 2026-11-29) : petits de 5 à 10 ans (mondes
/// enfantins), moyens de 11 à 14 (adolescents), grands à partir de 15 ans (jeunes, mondes technologiques).
enum Band { petits, moyens, grands }

Band bandForAge(int age) => age <= 10 ? Band.petits : age <= 14 ? Band.moyens : Band.grands;

class Universe {
  const Universe({
    required this.id,
    this.band = Band.petits,
    required this.boy,
    required this.mascot,
    required this.objects,
    required this.container,
    required this.bg1,
    required this.bg2,
    required this.primary,
    required this.onPrimary,
    required this.onCard,
    required this.stickers,
    required this.decor,
    required this.scene,
    this.night = false,
  });

  /// Ce qui se passe à l'écran à chaque bonne réponse.
  final Scene scene;

  final String id;
  final Band band;

  /// Genre du monde (ADR 0014) ; null : monde mixte (moyens et grands).
  final bool? boy;

  /// Codes Twemoji : mascotte, objets (petits / grands nombres), contenant, autocollants (12), décor (6).
  final String mascot, container;
  final List<String> objects, stickers, decor;

  /// Couleurs vérifiées par `tool/contrast.py` (AA). [onCard] = couleur d'accent sur carte blanche.
  final Color bg1, bg2, primary, onPrimary, onCard;

  /// Fond sombre : texte clair directement sur le fond (titres) ; le reste reste sur cartes blanches.
  final bool night;

  Color get onBackground => night ? Colors.white : const Color(0xFF1B211D);
}

const universes = <Universe>[
  Universe(
    id: 'robots',
    scene: Scene('2699', Motion.spin, ['1f4a1', '1f529', '1f50b']),
    boy: true,
    mascot: '1f916',
    objects: ['2699', '1f50b'],
    container: '1f9f0',
    bg1: Color(0xFFE3F0FA),
    bg2: Color(0xFFC9DFF0),
    primary: Color(0xFF1F5F8B),
    onPrimary: Colors.white,
    onCard: Color(0xFF1F5F8B),
    stickers: ['1f916', '2699', '1f529', '1f50b', '1f4a1', '1f527', '1f9be', '1f6f8', '1f50c', '1f4e1', '1f579', '1f9f2'],
    decor: ['2699', '1f529', '1f527', '1f50c', '1f4a1', '1f9f2'],
  ),
  Universe(
    id: 'voitures',
    scene: Scene('1f3ce', Motion.cross, ['1f3c1', '1f3c6']),
    boy: true,
    mascot: '1f3ce',
    objects: ['1f697', '1f69a'],
    container: '1f3e0',
    bg1: Color(0xFFFFF3E0),
    bg2: Color(0xFFFFE0B2),
    primary: Color(0xFFB71C1C),
    onPrimary: Colors.white,
    onCard: Color(0xFFB71C1C),
    stickers: ['1f3ce', '1f697', '1f693', '1f692', '1f691', '1f68c', '1f69c', '1f69a', '1f3c1', '1f6a6', '1f6de', '1f3c6'],
    decor: ['1f3c1', '1f6a6', '1f6de', '26fd', '1f3c6', '1f68c'],
  ),
  Universe(
    id: 'espace',
    scene: Scene('1f680', Motion.rise, ['1f320', '1fa90', '2728']),
    boy: true,
    mascot: '1f9d1-200d-1f680',
    objects: ['1fa90', '1f6f0'],
    container: '1f680',
    bg1: Color(0xFF1A1F4A),
    bg2: Color(0xFF2D1E5C),
    primary: Color(0xFFFFC83D),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFF5E35B1),
    stickers: ['1f9d1-200d-1f680', '1f680', '1fa90', '1f319', '1f320', '1f6f0', '2604', '1f30d', '1f30c', '1f6f8', '1f52d', '1f4e1'],
    decor: ['1f319', '1f320', '2604', '1f30c', '1fa90', '1f30d'],
    night: true,
  ),
  Universe(
    id: 'fees',
    scene: Scene('1f9da-200d-2640-fe0f', Motion.fly, ['1f338', '2728', '1f337']),
    boy: false,
    mascot: '1f9da-200d-2640-fe0f',
    objects: ['1f98b', '1f338'],
    container: '1f9fa',
    bg1: Color(0xFFF6E8F8),
    bg2: Color(0xFFE3F4FB),
    primary: Color(0xFF7B1FA2),
    onPrimary: Colors.white,
    onCard: Color(0xFF7B1FA2),
    stickers: ['1f9da-200d-2640-fe0f', '1f98b', '1f338', '1f344', '2728', '1f308', '1f337', '1fa84', '1f33c', '1f41e', '1f41d', '1f9fa'],
    decor: ['1f338', '1f337', '2728', '1f33c', '1f344', '1f308'],
  ),
  Universe(
    id: 'mode',
    scene: Scene('1f457', Motion.spin, ['1f380', '2728', '1f48d']),
    boy: false,
    mascot: '1f483',
    objects: ['1f457', '1f380'],
    container: '1f9f3',
    bg1: Color(0xFFFDE7EF),
    bg2: Color(0xFFFFF6E0),
    primary: Color(0xFFAD1457),
    onPrimary: Colors.white,
    onCard: Color(0xFFAD1457),
    stickers: ['1f483', '1f457', '1f460', '1f45c', '1f453', '1f380', '1f48d', '1f452', '1fa9e', '1f9f5', '1f45b', '1f45a'],
    decor: ['1f380', '1f9f5', '1f452', '1f48d', '1f461', '1fa9e'],
  ),
  Universe(
    id: 'princesses',
    scene: Scene('1f451', Motion.drop, ['1f48e', '2728', '1f339']),
    boy: false,
    mascot: '1f478',
    objects: ['1f451', '1f48e'],
    container: '1f381',
    bg1: Color(0xFFEEE8F8),
    bg2: Color(0xFFFFF7CC),
    primary: Color(0xFF5E2A8C),
    onPrimary: Colors.white,
    onCard: Color(0xFF5E2A8C),
    stickers: ['1f478', '1f3f0', '1f451', '1f984', '1f48e', '1f3a0', '1f339', '1f438', '1f9a2', '1f381', '1f3b6', '1f4dc'],
    decor: ['1f3f0', '1f339', '1f984', '1f3b6', '1f48e', '1f3a0'],
  ),
  // ——— 11 à 14 ans (ADR 0090 ; mondes des 12 ans et plus de l'ADR 0066) ———
  Universe(
    id: 'mars',
    band: Band.moyens,
    scene: Scene('1f680', Motion.rise, ['1f534', '2728', '1f30c']),
    boy: null,
    mascot: '1f469-200d-1f680',
    objects: ['1f4e1', '1faa8'],
    container: '1f6f0',
    bg1: Color(0xFF2B1410),
    bg2: Color(0xFF4A1F14),
    primary: Color(0xFFFF8A50),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFFB23C17),
    stickers: ['1f469-200d-1f680', '1f680', '1f6f0', '1f4e1', '1faa8', '1f534', '1f52d', '1f30c', '1f6f8', '2604', '1f30d', '1f4a0'],
    decor: ['1f534', '1f6f0', '1f4e1', '2604', '1f30c', '1f52d'],
    night: true,
  ),
  Universe(
    id: 'studio',
    band: Band.moyens,
    scene: Scene('1f3b8', Motion.spin, ['1f3b5', '1f3b6', '2728']),
    boy: null,
    mascot: '1f3a7',
    objects: ['1f3b5', '1f3ae'],
    container: '1f3b9',
    bg1: Color(0xFF1E1B2E),
    bg2: Color(0xFF2D2350),
    primary: Color(0xFF4DD0E1),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFF6A1B9A),
    stickers: ['1f3a7', '1f3b5', '1f3ae', '1f3b9', '1f3b8', '1f3b6', '1f3a4', '1f39a', '1f3ac', '1f4f7', '1f3a8', '1f4bb'],
    decor: ['1f3b5', '1f3b6', '1f3ae', '1f39a', '1f3ac', '1f3b9'],
    night: true,
  ),
  Universe(
    id: 'monde',
    band: Band.moyens,
    scene: Scene('2708', Motion.cross, ['1f30d', '1f4f8', '2728']),
    boy: null,
    mascot: '1f30d',
    objects: ['1f9f3', '1f4f7'],
    container: '1f4d4',
    bg1: Color(0xFFFFF8E1),
    bg2: Color(0xFFFFECB3),
    primary: Color(0xFFBF360C),
    onPrimary: Colors.white,
    onCard: Color(0xFFBF360C),
    stickers: ['1f30d', '2708', '1f9f3', '1f4f7', '1f4d4', '1f5fc', '1f5fd', '1f3ef', '1f3db', '1f6e9', '1f686', '1f3ab'],
    decor: ['2708', '1f5fc', '1f5fd', '1f3ef', '1f30d', '1f686'],
  ),
  // ——— 15 ans et plus (ADR 0090) : mondes technologiques et studieux, de nuit ———
  Universe(
    id: 'codelab',
    band: Band.grands,
    scene: Scene('1f4bb', Motion.spin, ['1f4a1', '1f9e9', '2705']),
    boy: null,
    mascot: '1f4bb',
    objects: ['1f9e9', '1f4a1'],
    container: '1f9f0',
    bg1: Color(0xFF0F1B2D),
    bg2: Color(0xFF16283F),
    primary: Color(0xFF4FC3F7),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFF01579B),
    stickers: ['1f4bb', '1f9e9', '1f4a1', '1f50c', '1f50b', '1f4e1', '1f522', '1f50d', '2705', '1f916', '2699', '1f527'],
    decor: ['1f4bb', '1f9e9', '1f50c', '1f522', '1f4a1', '2699'],
    night: true,
  ),
  Universe(
    id: 'orbite',
    band: Band.grands,
    scene: Scene('1f6f0', Motion.rise, ['2604', '1f30c', '2728']),
    boy: null,
    mascot: '1f9d1-200d-1f680',
    objects: ['1f6f0', '1f680'],
    container: '1f30c',
    bg1: Color(0xFF0B1026),
    bg2: Color(0xFF1B2247),
    primary: Color(0xFFB388FF),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFF4527A0),
    stickers: ['1f6f0', '1f680', '1f30c', '1fa90', '2604', '1f319', '1f30d', '1f52d', '1f4e1', '1f9d1-200d-1f680', '1f321', '1f50b'],
    decor: ['1f6f0', '1fa90', '2604', '1f319', '1f30c', '1f52d'],
    night: true,
  ),
  Universe(
    id: 'recherche',
    band: Band.grands,
    scene: Scene('1f52c', Motion.drop, ['1f9ea', '1f9ec', '2728']),
    boy: null,
    mascot: '1f9d1-200d-1f52c',
    objects: ['1f9ea', '1f9ec'],
    container: '1f52c',
    bg1: Color(0xFF0E2421),
    bg2: Color(0xFF15352F),
    primary: Color(0xFF64FFDA),
    onPrimary: Color(0xFF1B211D),
    onCard: Color(0xFF00695C),
    stickers: ['1f9ea', '1f9ec', '1f52c', '1f52d', '1f321', '1f4a1', '1f50d', '1f4d0', '2705', '1f9e9', '1f4e1', '1f30d'],
    decor: ['1f9ea', '1f9ec', '1f52c', '1f321', '1f50d', '1f4d0'],
    night: true,
  ),
];

/// Les mondes proposés à un enfant (ADR 0014, 0066) : ceux de sa tranche d'âge ; chez les petits, ceux de son genre.
List<Universe> worldsFor(int age, bool? boy) => [
      for (final u in universes)
        if (u.band == bandForAge(age) && (u.boy == null || boy == null || u.boy == boy)) u,
    ];

Universe universeById(String? id) => universes.firstWhere((u) => u.id == id, orElse: () => universes.first);

/// Les mots d'un univers (content/univers.yaml).
class UniverseWords {
  UniverseWords(Map<String, dynamic> raw) : this._(localized(raw));
  UniverseWords._(Map<String, dynamic> j)
      : name = j['nom'] as String,
        firstName = j['prenom'] as String,
        mascotName = j['mascotte'] as String,
        container = j['contenant'] as String,
        intro = j['intro'] as String,
        story = [for (final e in j['histoire'] as List) e as String],
        objects = [
          for (final o in j['objets'] as List) Noun((o as List)[0] as String, o[1] as String, o.length > 2 && o[2] == 'f'),
        ];
  final String name, firstName, mascotName, container, intro;
  final List<Noun> objects;

  /// Épisodes du fil d'histoire (ADR 0017) : un par séance finie ; le dernier reste affiché ensuite.
  final List<String> story;

  /// Épisode gagné après [sessions] séances (null avant la première : on montre l'intro).
  int? episode(int sessions) => sessions <= 0 ? null : (sessions - 1).clamp(0, story.length - 1);
}

Future<Map<String, UniverseWords>> loadUniverseWords() async {
  final j = jsonDecode(await rootBundle.loadString('assets/content/univers.json')) as Map<String, dynamic>;
  return {
    for (final e in (j['univers'] as Map).entries) e.key as String: UniverseWords(Map<String, dynamic>.from(e.value as Map)),
  };
}

/// Fond d'univers : dégradé + décor en filigrane (jamais derrière un texte sans carte, docs/design.md § 4).
class UniverseBackground extends StatelessWidget {
  const UniverseBackground({super.key, required this.universe, required this.child, this.lesson = false});
  final Universe universe;
  final Widget child;

  /// Cours, découverte, rappel, explication (ADR 0078) : une page de cahier à grands carreaux au lieu du décor du monde,
  /// pour que l'enfant voie d'un coup d'œil qu'on apprend (et pas qu'on s'exerce). Demande d'Antsa du 2026-11-15.
  final bool lesson;

  // Jamais dans la bande du haut (titre, boutons) : y ≥ -0.4.
  static const _spots = [
    Alignment(-0.88, -0.35), Alignment(0.9, -0.1), Alignment(-0.75, 0.35),
    Alignment(0.8, 0.55), Alignment(-0.25, 0.92), Alignment(0.35, 0.15),
  ];

  /// Le papier du cahier de cours : crème, lignes bleu pâle, marge rouge pâle (décor seulement, jamais porteur de sens).
  static const lessonPaper = Color(0xFFFFFBF0);

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
          child: lesson
              ? const DecoratedBox(
                  decoration: BoxDecoration(color: lessonPaper),
                  child: CustomPaint(painter: _NotebookPainter()),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [universe.bg1, universe.bg2],
                    ),
                  ),
                  child: Stack(fit: StackFit.expand, children: [
                    for (final (i, code) in universe.decor.indexed)
                      Align(alignment: _spots[i % _spots.length], child: Art(code, size: 64, opacity: universe.night ? 0.22 : 0.12)),
                  ]),
                ),
        ),
        Positioned.fill(child: child),
      ]);
}


/// Lignes de cahier (grands carreaux simplifiés) et marge.
class _NotebookPainter extends CustomPainter {
  const _NotebookPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFFC9DDF2)
      ..strokeWidth = 1.2;
    final thin = Paint()
      ..color = const Color(0xFFE6EEF8)
      ..strokeWidth = 1;
    // Calme derrière le texte : une ligne tous les 40, une ligne fine au milieu.
    const step = 40.0;
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      canvas.drawLine(Offset(0, y + step / 2), Offset(size.width, y + step / 2), thin);
    }
    final margin = Paint()
      ..color = const Color(0xFFF2B8B8)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(size.width < 600 ? 20 : 48, 0), Offset(size.width < 600 ? 20 : 48, size.height), margin);
  }

  @override
  bool shouldRepaint(_NotebookPainter old) => false;
}
