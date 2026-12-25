/// Deterministic 32-bit seeded PRNG (Mulberry32) implemented without `dart:math`.
/// Guarantees identical level generation across all devices and Dart/Flutter versions.
class SeededRng {
  int _state;

  SeededRng(int seed) : _state = (seed ^ 0x9E3779B9) & 0xFFFFFFFF {
    if (_state == 0) {
      _state = 0x6D2B79F5;
    }
  }

  /// Mixes an integer level number into a well-distributed seed.
  factory SeededRng.forLevel(int level) {
    var x = (level + 1) & 0xFFFFFFFF;
    x = _imul32(x ^ (x >>> 16), 0x45D9F3B);
    x = _imul32(x ^ (x >>> 16), 0x45D9F3B);
    x = (x ^ (x >>> 16)) & 0xFFFFFFFF;
    return SeededRng(x);
  }

  static int _imul32(int a, int b) {
    final aHi = (a >>> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final low = aLo * bLo;
    final mid = ((aHi * bLo + aLo * bHi) & 0xFFFF) << 16;
    return (low + mid) & 0xFFFFFFFF;
  }

  /// Returns a pseudo-random 32-bit unsigned integer.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _imul32(t ^ (t >>> 15), t | 1);
    t = (t ^ ((t + _imul32(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// Returns a pseudo-random double in [0.0, 1.0).
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Returns a pseudo-random integer in [0, max).
  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Must be positive');
    }
    return nextUint32() % max;
  }

  /// Returns a pseudo-random integer in [min, maxInclusive].
  int range(int min, int maxInclusive) {
    if (maxInclusive <= min) return min;
    return min + nextInt(maxInclusive - min + 1);
  }

  /// Returns true with the given probability in [0.0, 1.0].
  bool nextBool([double probability = 0.5]) => nextDouble() < probability;

  /// Shuffles [list] in-place using Fisher-Yates.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
