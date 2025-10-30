// Decision utilities for AI probabilities
import 'dart:math' as math;

class DecisionUtils {
  static List<double> applyTemperature(List<double> probs, double temperature) {
    if (temperature == 1.0) return probs;
    final scaled = probs.map((p) => math.pow(p, 1.0 / temperature).toDouble()).toList();
    final s = scaled.fold<double>(0.0, (a, b) => a + b);
    if (s <= 0) return probs;
    return scaled.map((p) => p / s).toList();
  }

  static String decide(List<double> probs, {double threshold = 0.45, Map<int, String>? labels}) {
    final idx = _argmax(probs);
    final conf = probs[idx];
    if (conf < threshold) return (labels ?? defaultLabels)[1]!; // HOLD
    return (labels ?? defaultLabels)[idx]!;
  }

  static int _argmax(List<double> a) {
    var i = 0;
    var bestI = 0;
    var best = -1.0;
    for (final v in a) {
      if (v > best) {
        best = v;
        bestI = i;
      }
      i++;
    }
    return bestI;
  }

  static const Map<int, String> defaultLabels = {0: 'SELL', 1: 'HOLD', 2: 'BUY'};
}
