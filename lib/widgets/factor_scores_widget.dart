import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/factor_providers.dart';
import 'package:intl/intl.dart';

class FactorScoresWidget extends ConsumerWidget {
  final String symbol;
  const FactorScoresWidget({super.key, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncScores = ref.watch(factorScoresProvider(symbol));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.score, color: Colors.indigo.shade700),
                const SizedBox(width: 8),
                const Text(
                  'Bộ chỉ số cơ bản',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            asyncScores.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Text('Lỗi tải chỉ số: $e'),
              data: (scores) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Composite and sector rank
                    Row(
                      children: [
                        Expanded(
                          child: _scoreTile('Điểm tổng hợp', scores.compositeScore, _scoreColor(scores.compositeScore)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _rankTile('Xếp hạng ngành', scores.sectorRank, scores.sectorSize, scores.sector),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Factor grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 2.2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
                      children: [
                        _factorTile('Tăng trưởng', scores.growthScore),
                        _factorTile('Chất lượng', scores.qualityScore),
                        _factorTile('Định giá', scores.valuationScore),
                        _factorTile('Động lượng', scores.momentumScore),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Fair value
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.balance, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Giá trị hợp lý', style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(
                                  NumberFormat('#,###').format(scores.fairValue),
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _mosColor(scores.marginOfSafety).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _mosColor(scores.marginOfSafety).withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              'MOS ${(scores.marginOfSafety * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: _mosColor(scores.marginOfSafety),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _factorTile(String title, double score) {
    final color = _scoreColor(score);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: _darken(color))),
              const SizedBox(height: 2),
              Text('${score.toStringAsFixed(0)}/100', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          SizedBox(
            width: 64,
            child: LinearProgressIndicator(
              value: score / 100.0,
              minHeight: 6,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: color.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreTile(String title, double score, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: _darken(color))),
          const SizedBox(height: 6),
          Text('${score.toStringAsFixed(0)}/100', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _rankTile(String title, int rank, int size, String sector) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blueGrey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700)),
          const SizedBox(height: 6),
          Text('$rank/$size — $sector', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Color _scoreColor(double score) {
    if (score >= 70) return Colors.green;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  Color _mosColor(double mos) {
    if (mos >= 0.3) return Colors.green;
    if (mos >= 0.0) return Colors.orange;
    return Colors.red;
  }

  Color _darken(Color color, [double amount = .2]) {
    final hsl = HSLColor.fromColor(color);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}
