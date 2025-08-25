import 'package:flutter/material.dart';
import 'package:candlesticks/candlesticks.dart';
import 'dart:math';
import 'indicators.dart';
import 'signal_engine.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quotex Signal Generator v3.1',
      theme: ThemeData.dark(),
      home: const SignalHome(),
    );
  }
}

class SignalHome extends StatefulWidget {
  const SignalHome({super.key});
  @override
  State<SignalHome> createState() => _SignalHomeState();
}

class _SignalHomeState extends State<SignalHome> {
  List<Candle> candles = [];
  List<double> closes = [];
  String s1 = '...';
  String s2 = '...';
  String note = '';

  // parameters
  String asset = 'EURUSD';
  String timeframe = '1m';
  int emaFast = 5;
  int emaSlow = 20;
  int rsiPeriod = 14;
  int macdFast = 12;
  int macdSlow = 26;
  int macdSignal = 9;

  @override
  void initState() {
    super.initState();
    _seedData();
    _calc();
  }

  void _seedData() {
    final rnd = Random(7);
    double last = 1.0000;
    candles = List.generate(200, (i) {
      final drift = (i < 80 ? 0.0003 : (i < 140 ? -0.0002 : 0.0001));
      final shock = (rnd.nextDouble() - 0.5) * 0.0006;
      final change = drift + shock;
      final open = last;
      final close = open * (1 + change);
      final high = (open > close ? open : close) * (1 + rnd.nextDouble()*0.0008);
      final low  = (open < close ? open : close) * (1 - rnd.nextDouble()*0.0008);
      last = close;
      return Candle(date: DateTime.now().subtract(Duration(minutes: (200 - i))), open: open, high: high, low: low, close: close, volume: 1000);
    });
    closes = candles.map((c) => c.close).toList();
  }

  void _calc() {
    final results = SignalEngine.nextTwo(closes, emaFast: emaFast, emaSlow: emaSlow, rsiPeriod: rsiPeriod, macdFast: macdFast, macdSlow: macdSlow, macdSignal: macdSignal);
    setState(() {
      s1 = '\${results[0].direction} • \${(results[0].confidence*100).toStringAsFixed(0)}%';
      s2 = '\${results[1].direction} • \${(results[1].confidence*100).toStringAsFixed(0)}%';
      note = results[0].reason;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quotex Signal Generator v3.1')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(8.0), child: Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: asset, items: ['EURUSD','GBPUSD','USDJPY'].map((s)=>DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v){ if(v!=null) setState(()=>asset=v);})),
          const SizedBox(width:8),
          DropdownButton<String>(value: timeframe, items: ['1m','5m','15m'].map((s)=>DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v){ if(v!=null) setState(()=>timeframe=v);}),
          const SizedBox(width:8),
          ElevatedButton(onPressed: _calc, child: const Text('Apply')),
        ])),
        Expanded(child: Candlesticks(candles: candles)),
        Padding(padding: const EdgeInsets.all(12.0), child: Column(children: [
          Row(children: [
            Expanded(child: _ParamField(label: 'EMA fast', value: emaFast.toString(), onChanged: (v) => emaFast = int.tryParse(v) ?? emaFast)),
            const SizedBox(width:8),
            Expanded(child: _ParamField(label: 'EMA slow', value: emaSlow.toString(), onChanged: (v) => emaSlow = int.tryParse(v) ?? emaSlow)),
          ]),
          const SizedBox(height:8),
          Row(children: [
            Expanded(child: _ParamField(label: 'RSI period', value: rsiPeriod.toString(), onChanged: (v) => rsiPeriod = int.tryParse(v) ?? rsiPeriod)),
            const SizedBox(width:8),
            Expanded(child: _ParamField(label: 'MACD fast', value: macdFast.toString(), onChanged: (v) => macdFast = int.tryParse(v) ?? macdFast)),
          ]),
          const SizedBox(height:8),
          Row(children: [
            Expanded(child: _ParamField(label: 'MACD slow', value: macdSlow.toString(), onChanged: (v) => macdSlow = int.tryParse(v) ?? macdSlow)),
            const SizedBox(width:8),
            Expanded(child: _ParamField(label: 'MACD signal', value: macdSignal.toString(), onChanged: (v) => macdSignal = int.tryParse(v) ?? macdSignal)),
          ]),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal:12.0, vertical:8), child: Row(children: [
          Expanded(child: _InfoCard(title: 'Next 1', value: s1)),
          const SizedBox(width:8),
          Expanded(child: _InfoCard(title: 'Next 2', value: s2)),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal:12.0, vertical:8), child: Text(note)),
        Padding(padding: const EdgeInsets.symmetric(horizontal:12.0, vertical:8), child: Row(children: [
          Expanded(child: ElevatedButton(onPressed: _calc, child: const Text('Refresh'))),
          const SizedBox(width:8),
          Expanded(child: ElevatedButton(onPressed: (){}, child: const Text('Auto (coming soon)'))),
        ])),
        const SizedBox(height:10),
      ]),
    );
  }
}

class _ParamField extends StatelessWidget {
  final String label;
  final String value;
  final Function(String) onChanged;
  const _ParamField({required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final ctrl = TextEditingController(text: value);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize:12)),
      const SizedBox(height:6),
      TextField(controller: ctrl, keyboardType: TextInputType.number, onChanged: onChanged, decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal:8, vertical:10))),
    ]);
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  const _InfoCard({required this.title, required this.value});
  @override
  Widget build(BuildContext context) {
    return Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height:6), Text(value, style: const TextStyle(fontSize:16))])));
  }
}