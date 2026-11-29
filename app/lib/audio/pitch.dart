/// Écoute du vrai piano (ADR 0083) : hauteur d'une note par la méthode YIN (de Cheveigné & Kawahara, « YIN, a fundamental
/// frequency estimator for speech and music », JASA 111(4), 2002, doi:10.1121/1.1458024), calculée dans l'app. Le son du
/// micro n'est ni enregistré ni envoyé (CLAUDE.md règle 5).
library;

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Fréquence fondamentale d'un paquet d'échantillons, ou null si le son n'a pas de hauteur claire (bruit, silence).
/// [threshold] : seuil de la différence normalisée (0,15 : valeur courante pour la musique, **Supposé**).
double? yinPitch(
  Float64List x,
  int sampleRate, {
  double threshold = 0.15,
  double fallback = 0.35,
  double minHz = 60,
  double maxHz = 1400,
}) {
  final maxTau = min(x.length ~/ 2, (sampleRate / minHz).ceil());
  final minTau = max(2, (sampleRate / maxHz).floor());
  if (maxTau <= minTau + 2) return null;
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
  // Différence normalisée cumulée (étape 3 de YIN).
  final cmnd = Float64List(maxTau + 1)..[0] = 1;
  var running = 0.0;
  for (var tau = 1; tau <= maxTau; tau++) {
    running += d[tau];
    cmnd[tau] = running == 0 ? 1 : d[tau] * tau / running;
  }
  double at(int tau) {
    // Interpolation parabolique autour du minimum.
    final a = cmnd[tau - 1], b = cmnd[tau], c = cmnd[tau + 1];
    final den = a - 2 * b + c;
    final shift = den == 0 ? 0.0 : (a - c) / (2 * den);
    return sampleRate / (tau + shift);
  }

  var best = minTau;
  for (var tau = minTau; tau < maxTau; tau++) {
    if (cmnd[tau] < threshold) {
      while (tau + 1 < maxTau && cmnd[tau + 1] < cmnd[tau]) {
        tau++;
      }
      return at(tau);
    }
    if (cmnd[tau] < cmnd[best]) best = tau;
  }
  // Pas de creux sous le seuil (piano réel : bruit, partiels décalés) : le plus profond, s'il est assez net (étape 4 de
  // YIN : meilleur minimum quand aucun ne passe le seuil).
  return cmnd[best] < fallback ? at(best) : null;
}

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
  NoteDetector({this.sampleRate = 22050, this.maxCents = 50});
  final int sampleRate;

  /// Écart toléré avec une vraie note (un piano mal accordé reste reconnu jusqu'à un quart de ton).
  final double maxCents;

  final double _noise = 0.003;
  double _prev = 0, _prev2 = 0;
  int _armed = 0, _count = 0, _sinceEmit = 99;
  bool _attackUsed = true;
  int? _current, _candidate;
  final _history = <double>[];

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
    final gate = max(0.008, min(noise, 0.015) * 2.0);
    _history.add(rms);
    if (_history.length > 43) _history.removeAt(0);
    _sinceEmit++;
    int? out;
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
        final hz = yinPitch(x, sampleRate, minHz: 90);
        if (hz != null) {
          final (n, cents) = nearestNote(hz);
          if (cents.abs() <= maxCents) m = n;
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
        final changed = m != _current;
        final repeated = !changed && _armed == 1 && !_attackUsed;
        if (_count >= 2 && (changed || repeated)) {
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
  static Stream<int> notes() {
    final detector = NoteDetector();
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
