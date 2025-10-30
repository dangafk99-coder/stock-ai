import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/stock_providers.dart';

class TechnicalIndicatorsWidget extends ConsumerWidget {
  final String symbol;

  const TechnicalIndicatorsWidget({
    super.key,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysisAsync = ref.watch(technicalAnalysisProvider(symbol));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                const Text(
                  'Phân tích kỹ thuật',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            analysisAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stack) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Không thể tải phân tích: $error',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),
              data: (analysis) => _buildAnalysisContent(analysis),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisContent(Map<String, dynamic> analysis) {
    final signal = analysis['signal'] as String;
    final strength = (analysis['strength'] as num).toDouble();
    final reasons = (analysis['reasons'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];
    final indicators = analysis['indicators'] as Map<String, dynamic>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Overall Signal
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _getSignalColor(signal).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _getSignalColor(signal)),
          ),
          child: Row(
            children: [
              Icon(
                _getSignalIcon(signal),
                color: _getSignalColor(signal),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tín hiệu: ${_getSignalText(signal)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _getSignalColor(signal),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Độ tin cậy: ${(strength * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Technical Indicators Grid
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 2.5,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            _buildIndicatorCard('RSI', indicators['rsi'], _formatRSI),
            _buildIndicatorCard('MACD', indicators['macd'], _formatMACD),
            _buildIndicatorCard('Williams %R', indicators['williamsR'], _formatWilliamsR),
            _buildIndicatorCard('Bollinger', indicators['bollingerMiddle'], _formatBollinger),
          ],
        ),
        
        const SizedBox(height: 16),
        
        // Reasons
        const Text(
          'Phân tích chi tiết:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...reasons.map((reason) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.fiber_manual_record,
                size: 8,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reason,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Widget _buildIndicatorCard(String title, dynamic value, String Function(dynamic) formatter) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formatter(value),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getSignalColor(String signal) {
    switch (signal) {
      case 'BUY':
        return Colors.green;
      case 'SELL':
        return Colors.red;
      case 'HOLD':
      default:
        return Colors.orange;
    }
  }

  IconData _getSignalIcon(String signal) {
    switch (signal) {
      case 'BUY':
        return Icons.trending_up;
      case 'SELL':
        return Icons.trending_down;
      case 'HOLD':
      default:
        return Icons.trending_flat;
    }
  }

  String _getSignalText(String signal) {
    switch (signal) {
      case 'BUY':
        return 'MUA';
      case 'SELL':
        return 'BÁN';
      case 'HOLD':
      default:
        return 'GIỮ';
    }
  }

  String _formatRSI(dynamic value) {
    if (value == null) return 'N/A';
    final rsi = value as double;
    if (rsi < 30) {
      return '${rsi.toStringAsFixed(1)} (Quá bán)';
    } else if (rsi > 70) {
      return '${rsi.toStringAsFixed(1)} (Quá mua)';
    } else {
      return rsi.toStringAsFixed(1);
    }
  }

  String _formatMACD(dynamic value) {
    if (value == null) return 'N/A';
    final macd = value as double;
    return macd.toStringAsFixed(2);
  }

  String _formatWilliamsR(dynamic value) {
    if (value == null) return 'N/A';
    final williamsR = value as double;
    return '${williamsR.toStringAsFixed(1)}%';
  }

  String _formatBollinger(dynamic value) {
    if (value == null) return 'N/A';
    final price = value as double;
    return price.toStringAsFixed(0);
  }
}