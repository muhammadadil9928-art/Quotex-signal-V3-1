import 'dart:math';

class Indicators {
  static List<double> ema(List<double> closes, int period) {
    if (closes.isEmpty) return [];
    final k = 2 / (period + 1);
    final out = <double>[];
    double emaPrev = closes.first;
    for (int i = 0; i < closes.length; i++) {
      final v = i == 0 ? emaPrev : closes[i] * k + emaPrev * (1 - k);
      out.add(v);
      emaPrev = v;
    }
    return out;
  }

  static List<double> rsi(List<double> closes, int period) {
    if (closes.length < period + 1) return List<double>.filled(closes.length, double.nan);
    final out = List<double>.filled(closes.length, double.nan);
    double gain = 0, loss = 0;
    for (int i = 1; i <= period; i++) {
      final change = closes[i] - closes[i - 1];
      if (change >= 0) gain += change; else loss -= change;
    }
    gain /= period;
    loss /= period;
    double rs = loss == 0 ? 0 : gain / (loss == 0 ? 1e-9 : loss);
    out[period] = 100 - (100 / (1 + rs));

    for (int i = period + 1; i < closes.length; i++) {
      final change = closes[i] - closes[i - 1];
      final up = max(change, 0);
      final down = max(-change, 0);
      gain = (gain * (period - 1) + up) / period;
      loss = (loss * (period - 1) + down) / period;
      rs = loss == 0 ? 0 : gain / (loss == 0 ? 1e-9 : loss);
      out[i] = 100 - (100 / (1 + rs));
    }
    return out;
  }

  static Map<String, List<double>> macd(List<double> closes, {int fast=12, int slow=26, int signal=9}) {
    final emaFast = ema(closes, fast);
    final emaSlow = ema(closes, slow);
    final macdLine = List<double>.generate(closes.length, (i) => emaFast[i] - emaSlow[i]);
    final signalLine = ema(macdLine, signal);
    final hist = List<double>.generate(closes.length, (i) => macdLine[i] - signalLine[i]);
    return {'macd': macdLine, 'signal': signalLine, 'hist': hist};
  }
}