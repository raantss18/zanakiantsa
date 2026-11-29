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
  for (var tau = minTau; tau < maxTau; tau++) {
    if (cmnd[tau] < threshold) {
      while (tau + 1 < maxTau && cmnd[tau + 1] < cmnd[tau]) {
        tau++;
      }
      // Interpolation parabolique autour du minimum.
      final a = cmnd[tau - 1], b = cmnd[tau], c = cmnd[tau + 1];
      final den = a - 2 * b + c;
      final shift = den == 0 ? 0.0 : (a - c) / (2 * den);
      return sampleRate / (tau + shift);
    }
  }
  return null;
}

/// Note MIDI la plus proche d'une fréquence, et l'écart en cents.
(int, double) nearestNote(double hz) {
  final exact = 69 + 12 * log(hz / 440) / ln2;
  final m = exact.round();
  return (m, (exact - m) * 100);
}

/// Repère les notes jouées dans le flux du micro : une attaque (le volume monte d'un coup), puis la hauteur lue dans le
/// paquet suivant, une fois le choc du marteau passé (~46 ms). Une note n'est donnée qu'une fois par attaque.
class NoteDetector {
  NoteDetector({this.sampleRate = 22050, this.maxCents = 50});
  final int sampleRate;

  /// Écart toléré avec une vraie note (un piano mal accordé reste reconnu jusqu'à un quart de ton).
  final double maxCents;

  double _noise = 0.005, _last = 0;
  bool _armed = false;

  /// Un paquet d'échantillons (-1…1) ; renvoie la note jouée s'il y en a une nouvelle.
  int? add(Float64List x) {
    var e = 0.0;
    for (final v in x) {
      e += v * v;
    }
    final rms = sqrt(e / x.length);
    int? note;
    if (_armed) {
      _armed = false;
      final hz = yinPitch(x, sampleRate);
      if (hz != null) {
        final (m, cents) = nearestNote(hz);
        if (cents.abs() <= maxCents) note = m;
      }
    } else if (rms > max(0.02, _noise * 4) && rms > _last * 1.8) {
      _armed = true; // attaque : la hauteur se lit au paquet suivant
    }
    // Le bruit de fond suit lentement les moments calmes.
    if (rms < _noise * 3) _noise = 0.95 * _noise + 0.05 * rms;
    _last = rms;
    return note;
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
