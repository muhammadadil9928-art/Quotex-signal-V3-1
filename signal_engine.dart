import 'dart:math';
import 'indicators.dart';

class SignalResult {
  final String direction;
  final double confidence;
  final String reason;
  SignalResult(this.direction, this.confidence, this.reason);
}

class SignalEngine {
  /// parameters: emaFast, emaSlow, rsiPeriod, macdFast, macdSlow, macdSignal
  static SignalResult generate(List<double> closes, {int emaFast=5, int emaSlow=20, int rsiPeriod=14, int macdFast=12, int macdSlow=26, int macdSignal=9}) {
    if (closes.length < max(emaSlow, max(rsiPeriod, macdSlow)) + 5) {
      return SignalResult('HOLD', 0.4, 'Not enough data');
    }
    final emaF = Indicators.ema(closes, emaFast);
    final emaS = Indicators.ema(closes, emaSlow);
    final rsi = Indicators.rsi(closes, rsiPeriod);
    final macd = Indicators.macd(closes, fast: macdFast, slow: macdSlow, signal: macdSignal);
    final hist = macd['hist']!;

    bool bullCross = emaF.last > emaS.last && emaF[emaF.length-2] <= emaS[emaS.length-2];
    bool bearCross = emaF.last < emaS.last && emaF[emaF.length-2] >= emaS[emaS.length-2];

    final lastRsi = rsi.last.isNaN ? 50 : rsi.last;
    bool rsiBull = lastRsi > 50 && lastRsi < 70;
    bool rsiBear = lastRsi < 50 && lastRsi > 30;

    final mom = hist.last - hist[hist.length - 2];
    bool macdBull = hist.last > 0 && mom > 0;
    bool macdBear = hist.last < 0 && mom < 0;

    int upVotes = 0, downVotes = 0;
    if (bullCross) upVotes++; if (bearCross) downVotes++;
    if (rsiBull) upVotes++; if (rsiBear) downVotes++;
    if (macdBull) upVotes++; if (macdBear) downVotes++;

    if (upVotes == 0 && downVotes == 0) return SignalResult('HOLD', 0.5, 'No confluence');

    final total = upVotes + downVotes;
    final conf = (max(upVotes, downVotes) / total) * 0.9 + 0.1;

    if (upVotes > downVotes) {
      return SignalResult('UP', conf, 'EMA/MACD/RSI confluence bullish');
    } else if (downVotes > upVotes) {
      return SignalResult('DOWN', conf, 'EMA/MACD/RSI confluence bearish');
    }
    return SignalResult('HOLD', 0.55, 'Mixed signals');
  }

  static List<SignalResult> nextTwo(List<double> closes, {int emaFast=5, int emaSlow=20, int rsiPeriod=14, int macdFast=12, int macdSlow=26, int macdSignal=9}) {
    final s1 = generate(closes, emaFast: emaFast, emaSlow: emaSlow, rsiPeriod: rsiPeriod, macdFast: macdFast, macdSlow: macdSlow, macdSignal: macdSignal);
    double nextClose = closes.last;
    if (s1.direction == 'UP') nextClose *= 1 + 0.0015;
    if (s1.direction == 'DOWN') nextClose *= 1 - 0.0015;
    final s2 = generate([...closes, nextClose], emaFast: emaFast, emaSlow: emaSlow, rsiPeriod: rsiPeriod, macdFast: macdFast, macdSlow: macdSlow, macdSignal: macdSignal);
    return [s1, s2];
  }
}