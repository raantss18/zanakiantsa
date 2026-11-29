/// Son de piano fabriqué par l'app (ADR 0082) : quelques partiels légèrement inharmoniques qui s'éteignent, comme une
/// corde frappée. Aucun échantillon tiré d'ailleurs, donc rien à créditer (comme les bruitages, ADR 0017).
library;

import 'dart:math';
import 'dart:typed_data';

import '../core/piano.dart';
import 'sfx.dart';

final _cache = <int, Uint8List>{};

/// Le son d'une touche (WAV 16 bits mono, 1,2 s), gardé après le premier appel.
Uint8List pianoWav(int midi) => _cache[midi] ??= wav(pianoSamples(midi));

/// Les échantillons d'une note : six partiels, inharmonicité B = 0,0004 (ordre de grandeur d'un piano, non mesuré), les
/// aigus s'éteignant plus vite ; attaque de 4 ms.
Float64List pianoSamples(int midi, {double seconds = 1.2}) {
  final f = frequency(midi);
  final out = Float64List((seconds * sampleRate).round());
  const b = 0.0004;
  for (var k = 1; k <= 6; k++) {
    final fk = k * f * sqrt(1 + b * k * k);
    if (fk > sampleRate / 2.2) break;
    final amp = 0.5 / pow(k, 1.4);
    final decay = 2.2 + 1.1 * k + f / 500;
    for (var i = 0; i < out.length; i++) {
      final t = i / sampleRate;
      out[i] += amp * exp(-decay * t) * sin(2 * pi * fk * t);
    }
  }
  const attack = 0.004, release = 0.03;
  for (var i = 0; i < out.length; i++) {
    final t = i / sampleRate;
    out[i] *= min(1.0, min(t / attack, (seconds - t) / release));
  }
  return out;
}
