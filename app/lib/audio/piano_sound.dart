/// Son de piano fabriqué par l'app (ADR 0082, revu 2026-11-29 par ADR 0086 : Antsa trouvait le son « désagréable » et
/// en retard). Aucun échantillon tiré d'ailleurs, donc rien à créditer (comme les bruitages, ADR 0017).
///
/// Modèle (synthèse additive d'une corde frappée, ordres de grandeur usuels, **Supposé** : réglé à l'oreille) :
/// - deux cordes par note, désaccordées d'un dixième de hertz : elles battent doucement, ce qui donne la chaleur ;
/// - les partiels sont un peu plus aigus que des harmoniques (inharmonicité) ;
/// - le marteau frappe la corde au septième de sa longueur : le 7e partiel disparaît presque, comme sur un vrai piano ;
/// - chaque partiel s'éteint en deux temps (chute rapide puis longue résonance), les aigus plus vite que les graves ;
/// - un petit bruit de feutre à l'attaque.
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/piano.dart';
import 'sfx.dart';

final _cache = <int, Uint8List>{};

/// Le son d'une touche en WAV 16 bits mono (22 050 Hz) : pour les tests et quand le moteur natif manque.
Uint8List pianoWav(int midi) => _cache[midi] ??= wav(pianoSamples(midi));

/// Les échantillons d'une note, de -1 à 1, à [rate] Hz.
Float64List pianoSamples(
  int midi, {
  double seconds = 1.6,
  int rate = sampleRate,
}) {
  final f = frequency(midi);
  final n = (seconds * rate).round();
  final out = Float64List(n);
  // Inharmonicité plus forte dans l'aigu (cordes courtes et raides).
  final b = 0.00008 * pow(f / 130.0, 0.9);
  // Résonance plus longue dans le grave.
  final tau2 = 2.6 * pow(261.6 / f, 0.45);
  final maxK = min(16, (rate / 2.2 / f).floor());
  for (var k = 1; k <= maxK; k++) {
    final fk = k * f * sqrt(1 + b * k * k);
    // Frappe au septième de la corde, pente douce des aigus.
    final amp = (sin(pi * k / 7).abs() + 0.05) / pow(k, 1.15);
    final slow = tau2 / (1 + 0.22 * (k - 1));
    final fast = slow / 7;
    for (final detune in const [-0.06, 0.06]) {
      final w = 2 * pi * (fk + detune * k);
      final phase = detune * 11.0 * k;
      for (var i = 0; i < n; i++) {
        final t = i / rate;
        out[i] +=
            0.5 *
            amp *
            (0.55 * exp(-t / fast) + 0.45 * exp(-t / slow)) *
            sin(w * t + phase);
      }
    }
  }
  // Bruit de feutre : 6 ms, doux.
  final r = Random(midi);
  var lp = 0.0;
  for (var i = 0; i < (0.006 * rate).round() && i < n; i++) {
    lp = 0.7 * lp + 0.3 * (r.nextDouble() * 2 - 1);
    out[i] += lp * 0.12 * (1 - i / (0.006 * rate));
  }
  // Attaque de 2 ms, fin douce, puis volume : un peu plus fort dans le grave, jamais saturé.
  var peak = 1e-9;
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    out[i] *= min(1.0, min(t / 0.002, (seconds - t) / 0.08));
    peak = max(peak, out[i].abs());
  }
  final gain = 0.55 * pow(261.6 / f, 0.15) / peak;
  for (var i = 0; i < n; i++) {
    out[i] = (out[i] * gain).clamp(-1.0, 1.0);
  }
  return out;
}

/// Le moteur de piano natif (MainActivity, Android) : les notes, préparées une fois, sont mélangées directement dans la
/// sortie audio à faible latence d'Android, plusieurs à la fois. Avant, chaque touche passait par le lecteur général
/// (arrêt de la voix, décodage d'un fichier) : un retard bien audible (signalé par Antsa sur sa Pad 7).
class PianoSound {
  static const _ch = MethodChannel('zanakiantsa/piano');
  static const rate = 48000;
  static final _loaded = <int>{};
  static bool _native = true;

  /// Prépare les notes [from] à [to] (le calcul se fait hors de l'écran, une note après l'autre).
  static Future<void> prepare(int from, int to) async {
    for (var m = from; m <= to; m++) {
      await _load(m);
    }
  }

  static Future<bool> _load(int m) async {
    if (!_native) return false;
    if (_loaded.contains(m)) return true;
    try {
      final s = await compute(_floats, m);
      await _ch.invokeMethod('load', {'midi': m, 'pcm': s});
      _loaded.add(m);
      return true;
    } on Object {
      _native = false; // pas de moteur natif (tests, autre système) : le lecteur général prend le relais
      return false;
    }
  }

  /// Joue une note tout de suite. [play] : le lecteur de secours, si le moteur natif manque. [gain] : la nuance, 1 = forte
  /// (ADR 0116) ; [ms] : la note s'éteint après ce temps (note piquée, ADR 0117).
  static Future<void> play(
    int m,
    Future<void> Function(Uint8List wav) fallback, {
    double gain = 1,
    int? ms,
  }) async {
    if (_native && (_loaded.contains(m) || await _load(m))) {
      _ch.invokeMethod('play', {'midi': m, 'gain': gain, 'ms': ?ms});
      return;
    }
    if (gain == 1 && ms == null) return fallback(pianoWav(m));
    final s = pianoSamples(m, seconds: ms == null ? 1.6 : max(0.1, ms / 1000));
    for (var i = 0; i < s.length; i++) {
      s[i] *= gain;
    }
    await fallback(wav(s));
  }

  /// La touche relâchée (staccato, ADR 0117) : la note s'éteint vite, comme sous l'étouffoir.
  static void stop(int m) {
    if (_native && _loaded.contains(m)) _ch.invokeMethod('stop', {'midi': m});
  }
}

Float32List _floats(int m) =>
    Float32List.fromList(pianoSamples(m, seconds: 2.2, rate: PianoSound.rate));
