/// Écoute du vrai piano (ADR 0083) : hauteur d'une note par la méthode YIN (de Cheveigné & Kawahara, « YIN, a fundamental
/// frequency estimator for speech and music », JASA 111(4), 2002, doi:10.1121/1.1458024), calculée dans l'app. Le son du
/// micro n'est ni enregistré ni envoyé (CLAUDE.md règle 5).
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Essai seulement (`--dart-define=DIAG_MIC=true`, jamais publié) : chaque paquet du micro écrit son volume et sa hauteur
/// dans le journal Android, pour régler la détection sur un vrai piano.
const diagMic = bool.fromEnvironment('DIAG_MIC');

/// Différence normalisée cumulée de YIN (étapes 2 et 3) pour les périodes de [maxHz] à [minHz] : `cmnd[tau]` proche de
/// 0 quand le son se répète toutes les `tau` échantillons.
Float64List yinCurve(
  Float64List x,
  int sampleRate, {
  double minHz = 60,
  double maxHz = 1400,
}) {
  final maxTau = min(x.length ~/ 2, (sampleRate / minHz).ceil());
  final w = x.length - maxTau;
  final d = Float64List(maxTau + 1);
  for (var tau = 1; tau <= maxTau; tau++) {
    var sum = 0.0;
    for (var j = 0; j < w; j++) {
      final diff = x[j] - x[j + tau];
      sum += diff * diff;
    }
    d[tau] = sum;
  }
  final cmnd = Float64List(maxTau + 1)..[0] = 1;
  var running = 0.0;
  for (var tau = 1; tau <= maxTau; tau++) {
    running += d[tau];
    cmnd[tau] = running == 0 ? 1 : d[tau] * tau / running;
  }
  return cmnd;
}

/// Fréquence fondamentale d'un paquet d'échantillons, ou null si le son n'a pas de hauteur claire (bruit, silence).
/// [threshold] : seuil de la différence normalisée (0,15 : valeur courante pour la musique, **Supposé**).
double? yinPitch(
  Float64List x,
  int sampleRate, {
  double threshold = 0.15,
  double fallback = 0.35,
  double minHz = 60,
  double maxHz = 1400,
}) => pitchFromCurve(
  yinCurve(x, sampleRate, minHz: minHz, maxHz: maxHz),
  sampleRate,
  threshold: threshold,
  fallback: fallback,
  maxHz: maxHz,
);

/// La hauteur lue sur une courbe de [yinCurve] (étapes 4 et 5 de YIN).
double? pitchFromCurve(
  Float64List cmnd,
  int sampleRate, {
  double threshold = 0.15,
  double fallback = 0.35,
  double maxHz = 1400,
}) {
  final maxTau = cmnd.length - 1;
  final minTau = max(2, (sampleRate / maxHz).floor());
  if (maxTau <= minTau + 2) return null;
  double at(int tau) {
    // Interpolation parabolique autour du minimum.
    final a = cmnd[tau - 1], b = cmnd[tau], c = cmnd[tau + 1];
    final den = a - 2 * b + c;
    final shift = den == 0 ? 0.0 : (a - c) / (2 * den);
    return sampleRate / (tau + shift);
  }

  var best = minTau;
  lastClarity = 1;
  for (var tau = minTau; tau < maxTau; tau++) {
    if (cmnd[tau] < threshold) {
      while (tau + 1 < maxTau && cmnd[tau + 1] < cmnd[tau]) {
        tau++;
      }
      // Vérification d'octave : si le creux à la moitié de la période est presque aussi profond, c'est la note une octave
      // plus haut (deux cordes qui battent rendent parfois le premier creux moins net).
      final half = (tau / 2).round();
      if (half - 1 >= minTau) {
        var h = half - 1;
        for (var u = half - 1; u <= half + 1; u++) {
          if (cmnd[u] < cmnd[h]) h = u;
        }
        if (cmnd[h] < cmnd[tau] + 0.06 && cmnd[h] < threshold * 1.6) tau = h;
      }
      lastClarity = cmnd[tau];
      lastBestHz = sampleRate / tau;
      return at(tau);
    }
    if (cmnd[tau] < cmnd[best]) best = tau;
  }
  lastClarity = cmnd[best];
  lastBestHz = sampleRate / best;
  // Pas de creux sous le seuil (piano réel : bruit, partiels décalés) : le plus profond, s'il est assez net (étape 4 de
  // YIN : meilleur minimum quand aucun ne passe le seuil).
  return cmnd[best] < fallback ? at(best) : null;
}

/// La note attendue est-elle dans le son ? Profondeur du creux de la courbe à sa période (±2,5 %), à son octave ou à
/// l'octave au-dessus (même nom de note) : 0 = sûrement elle, 1 = sûrement pas. C'est ce que font les apps qui
/// « attendent la bonne note » : vérifier la note demandée plutôt que deviner n'importe quelle note (un haut-parleur de
/// téléphone fausse l'octave et affaiblit les graves, vu sur la Pad 7 d'Antsa le 2026-11-29).
double expectedScore(Float64List cmnd, int sampleRate, int midi) {
  var best = 1.0;
  for (final k in const [0, 12]) {
    final tau = sampleRate / (440 * pow(2, (midi + k - 69) / 12));
    // ±1,8 % (moins d'un demi-ton, 5,9 %) ; un vrai creux (plus bas que ses voisins), pas la pente du creux d'une note voisine.
    final lo = (tau * 0.982).round(), hi = (tau * 1.018).round();
    for (var t = max(2, lo); t <= hi && t + 1 < cmnd.length; t++) {
      if (cmnd[t] < best && cmnd[t] <= cmnd[t - 1] && cmnd[t] <= cmnd[t + 1]) {
        best = cmnd[t];
      }
    }
  }
  return best;
}

/// Diagnostic (DIAG_MIC) : profondeur du meilleur creux de YIN au dernier appel (0 = hauteur très nette) et sa fréquence.
double lastClarity = 1, lastBestHz = 0;

/// Note MIDI la plus proche d'une fréquence, et l'écart en cents.
(int, double) nearestNote(double hz) {
  final exact = 69 + 12 * log(hz / 440) / ln2;
  final m = exact.round();
  return (m, (exact - m) * 100);
}

/// Repère les notes jouées dans le flux du micro (ADR 0083, revu après l'essai sur la Pad 7 d'Antsa le 2026-11-29 : le
/// fa joué juste après le mi n'était pas reconnu). Une note nouvelle est donnée :
/// - à une attaque (le volume monte nettement au-dessus des paquets d'avant) : la hauteur est cherchée dans les trois
///   paquets suivants, le temps que le choc du marteau passe ; une même note rejouée compte donc à nouveau ;
/// - ou quand une autre hauteur, stable sur deux paquets, remplace la note qui sonnait (notes liées : la précédente
///   résonne encore et le volume ne monte presque pas).
class NoteDetector {
  NoteDetector({this.sampleRate = 22050, this.maxCents = 50, this.expected});
  final int sampleRate;

  /// La note que l'exercice attend en ce moment (null : rythme, ou rien d'attendu) : si elle est dans le son, c'est
  /// elle, à la bonne octave ; sinon la hauteur est devinée comme avant (une autre note jouée reste une erreur).
  final int? Function()? expected;

  /// Écart toléré avec une vraie note (un piano mal accordé reste reconnu jusqu'à un quart de ton).
  final double maxCents;

  final double _noise = 0.003;
  double _prev = 0, _prev2 = 0;
  int _armed = 0, _count = 0, _sinceEmit = 99;
  bool _attackUsed = true;
  int? _current, _candidate;
  final _history = <double>[];
  double _lastScore = 1;
  int? _lastWant;

  /// Un paquet d'échantillons (-1…1) ; renvoie la note jouée s'il y en a une nouvelle.
  int? add(Float64List x) {
    var e = 0.0;
    for (final v in x) {
      e += v * v;
    }
    final rms = sqrt(e / x.length);
    // Bruit de la pièce : le plus faible volume des ~2 dernières secondes (avant, il ne suivait pas un bruit continu
    // et la fin d'une note, noyée dans ce bruit, donnait une fausse note grave).
    final noise = _history.isEmpty ? _noise : _history.reduce(min);
    // Plafonné : pendant un long passage lié, le volume ne retombe jamais et ce « bruit » montait jusqu'à cacher les notes.
    // Le plancher descend à 0,004 dans une pièce calme : un piano de téléphone arrive très faible (0,013 sur la Pad 7).
    final gate = max(0.004, min(noise, 0.015) * 2.5);
    _history.add(rms);
    if (_history.length > 43) _history.removeAt(0);
    _sinceEmit++;
    int? out;
    double? seen;
    var matched = false;
    if (rms < gate) {
      // Silence : la prochaine note, même identique, sera nouvelle.
      _current = _candidate = null;
      _armed = _count = 0;
    } else {
      // Attaque : le volume bondit au-dessus des deux paquets d'avant (une seule par note : pas pendant les 140 ms qui
      // suivent une note donnée, le temps que l'attaque finisse de monter).
      if (_sinceEmit >= 3 &&
          rms > 1.4 * min(_prev, _prev2) + gate * 0.5 &&
          rms > 1.25 * _prev) {
        _armed = 4;
        _attackUsed = false;
      }
      // Hauteur lue seulement quand le son est franc : pas dans la fin d'une note qui s'éteint dans le bruit.
      int? m;
      if (rms > gate * 1.6) {
        // Pas sous 90 Hz : les leçons ne descendent pas sous do3 (131 Hz), et une fausse note deux octaves trop grave
        // apparaissait dans la fin d'une note noyée dans le bruit.
        final curve = yinCurve(x, sampleRate, minHz: 90);
        final want = expected?.call();
        // La note attendue doit être nette (creux < 0,3) et la périodicité la plus forte du son (à 0,08 près) : sinon la fin
        // d'un ré laissait passer un do attendu (test « une autre note jouée… »).
        final deepest = curve
            .sublist(max(2, (sampleRate / 1400).floor()))
            .reduce(min);
        final score = want == null
            ? 1.0
            : expectedScore(curve, sampleRate, want);
        _lastScore = score;
        _lastWant = want;
        if (want != null && score < 0.3 && score <= deepest + 0.08) {
          m = want;
          matched = true;
          seen = 440 * pow(2, (want - 69) / 12).toDouble();
        } else {
          final hz = pitchFromCurve(curve, sampleRate);
          seen = hz;
          // Sans note attendue reconnue, seule une note bien nette compte (une autre note jouée = une erreur) : le mélange
          // de deux notes qui résonnent n'est pas une faute de l'enfant.
          if (hz != null && (want == null || lastClarity < 0.1)) {
            final (n, cents) = nearestNote(hz);
            if (cents.abs() <= maxCents) m = n;
          }
        }
      }
      if (m == null) {
        _candidate = null;
        _count = 0;
      } else {
        _count = m == _candidate ? _count + 1 : 1;
        _candidate = m;
        // Stable sur deux paquets (le paquet de l'attaque mêle souvent deux notes) ; puis nouvelle si la hauteur a changé,
        // ou si c'est la même note frappée à nouveau.
        // Même note frappée à nouveau : donnée seulement à la fin de la fenêtre d'attaque, si aucune autre hauteur n'est
        // apparue (sinon la note d'avant, qui résonne encore, était comptée deux fois).
        // Une note qui n'est pas celle attendue ne compte (comme erreur) que sur une vraie attaque : sinon la résonance de
        // la note d'avant passait pour une fausse note. La note attendue, elle, compte aussi liée, sans attaque.
        final changed =
            m != _current &&
            (matched || expected == null || (_armed > 0 && !_attackUsed));
        final repeated = m == _current && _armed == 1 && !_attackUsed;
        // La note attendue, très nette (creux < 0,12), compte dès le premier paquet : un son faible qui s'éteint vite n'a pas
        // toujours deux paquets au-dessus du seuil.
        final sure = matched && _lastScore < 0.12;
        if ((_count >= 2 || sure) && (changed || repeated)) {
          out = m;
          _current = m;
          _attackUsed = true;
          _sinceEmit = 0;
        }
      }
      if (_armed > 0) _armed--;
    }
    _prev2 = _prev;
    _prev = rms;
    if (diagMic) {
      debugPrint(
        'MIC rms=${rms.toStringAsFixed(4)} gate=${gate.toStringAsFixed(4)} hz=${seen?.toStringAsFixed(1)} '
        'clar=${lastClarity.toStringAsFixed(2)}@${lastBestHz.toStringAsFixed(0)} '
        'want=$_lastWant score=${_lastScore.toStringAsFixed(2)} '
        'note=${seen == null ? '-' : nearestNote(seen)} cand=$_candidate/$_count armed=$_armed out=$out',
      );
    }
    return out;
  }
}

/// Le micro de l'appareil (canal Android de MainActivity) : demande la permission, puis donne les notes jouées.
class PianoMicrophone {
  static const _control = MethodChannel('zanakiantsa/micro');
  static const _pcm = EventChannel('zanakiantsa/micro/pcm');

  /// Demande l'accès au micro (la fenêtre d'Android, la première fois) ; false si refusé ou indisponible.
  static Future<bool> permission() async {
    try {
      return await _control.invokeMethod<bool>('permission') ?? false;
    } on Object {
      return false;
    }
  }

  /// Les notes jouées, tant qu'on écoute.
  static Stream<int> notes({int? Function()? expected}) {
    final detector = NoteDetector(expected: expected);
    return _pcm.receiveBroadcastStream().transform(
      StreamTransformer.fromHandlers(
        handleData: (Object? data, EventSink<int> sink) {
          if (data is! Uint8List) return;
          // Lecture octet par octet : le tampon reçu n'est pas forcément aligné pour une vue 16 bits.
          final bytes = ByteData.sublistView(data);
          final x = Float64List(data.lengthInBytes ~/ 2);
          for (var k = 0; k < x.length; k++) {
            x[k] = bytes.getInt16(2 * k, Endian.little) / 32768;
          }
          final n = detector.add(x);
          if (n != null) sink.add(n);
        },
      ),
    );
  }
}
