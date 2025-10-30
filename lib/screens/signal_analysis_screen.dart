// Simple Signal Analysis screen (placeholder)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/realtime_providers.dart';
import '../ai/decision_utils.dart';

final thresholdProvider = StateProvider<double>((ref) => 0.45);

class SignalAnalysisScreen extends ConsumerStatefulWidget {
  const SignalAnalysisScreen({super.key});

  @override
  ConsumerState<SignalAnalysisScreen> createState() => _SignalAnalysisScreenState();
}

class _SignalAnalysisScreenState extends ConsumerState<SignalAnalysisScreen> {
  Map<String, dynamic>? modelInfo;

  @override
  void initState() {
    super.initState();
    _loadModelInfo();
  }

  Future<void> _loadModelInfo() async {
    try {
      final s = await rootBundle.loadString('assets/models/model_info.json');
      final j = jsonDecode(s) as Map<String, dynamic>;
      setState(() => modelInfo = j);
      if (j['threshold'] is num) {
        ref.read(thresholdProvider.notifier).state = (j['threshold'] as num).toDouble();
      }
    } catch (_) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(latestPricesProvider);
    final threshold = ref.watch(thresholdProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Signal Analysis')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Model: ${modelInfo?['model_type'] ?? 'N/A'}'),
            Text('Features: ${(modelInfo?['features'] as List?)?.length ?? 0}'),
            Text('Temperature: ${modelInfo?['temperature'] ?? 1.0}'),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Decision threshold'),
                Expanded(
                  child: Slider(
                    value: threshold,
                    onChanged: (v) => ref.read(thresholdProvider.notifier).state = v,
                    min: 0.2,
                    max: 0.8,
                    divisions: 12,
                    label: threshold.toStringAsFixed(2),
                  ),
                ),
              ],
            ),
            const Divider(),
            const Text('Latest prices'),
            Expanded(
              child: ListView(
                children: latest.values
                    .map((t) {
                      // Demo probabilities (placeholder). You can replace with real TFLite output.
                      final raw = [0.30, 0.30, 0.40];
                      final temp = (modelInfo?['temperature'] as num?)?.toDouble() ?? 1.0;
                      final probs = DecisionUtils.applyTemperature(raw, temp);
                      final decision = DecisionUtils.decide(probs, threshold: threshold,
                          labels: (modelInfo?['labels'] as Map?)?.map((k, v) => MapEntry(int.parse('$k'), '$v')));
                      return ListTile(
                        title: Text(t.symbol),
                        subtitle: Text('Price: ${t.price.toStringAsFixed(2)}  Vol: ${t.volume}'),
                        trailing: Text('Signal: $decision'),
                      );
                    })
                    .toList(),
              ),
            )
          ],
        ),
      ),
    );
  }
}
