import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import '../models/stock.dart';
import '../models/backtesting.dart';
import '../providers/backtesting_provider.dart';
import '../providers/stock_providers.dart';

class BacktestingScreen extends ConsumerStatefulWidget {
  final String? initialSymbol;

  const BacktestingScreen({super.key, this.initialSymbol});

  @override
  ConsumerState<BacktestingScreen> createState() => _BacktestingScreenState();
}

class _BacktestingScreenState extends ConsumerState<BacktestingScreen> {
  String _selectedSymbol = '';
  String _selectedStrategy = 'COMBINED';
  int _selectedDays = 90;

  @override
  void initState() {
    super.initState();
    _selectedSymbol = widget.initialSymbol ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final backtests = ref.watch(backtestsProvider);
    final stocks = ref.watch(vn30StocksStreamProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Backtest & Lịch sử'),
          elevation: 0,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Lịch sử'),
              Tab(text: 'Chạy test'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // History tab
            backtests.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Lỗi: $error'),
              ),
              data: (backtestList) {
                if (backtestList.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        const Text('Chưa có backtest nào'),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            DefaultTabController.of(context).animateTo(1);
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Chạy backtest'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: backtestList.length,
                  itemBuilder: (context, index) {
                    final backtest = backtestList[index];
                    return _buildBacktestCard(backtest);
                  },
                );
              },
            ),
            // Run backtest tab
            stocks.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text('Lỗi: $error')),
              data: (stockList) => _buildBacktestForm(stockList),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBacktestCard(BacktestResult backtest) {
    final isProfit = backtest.totalProfit >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 2,
      child: InkWell(
        onTap: () => _showBacktestDetails(backtest),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${backtest.symbol} - ${backtest.strategy}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${DateFormat('dd/MM/yyyy').format(backtest.startDate)} - ${DateFormat('dd/MM/yyyy').format(backtest.endDate)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isProfit ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${isProfit ? '+' : ''}${backtest.profitPercent.toStringAsFixed(2)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _buildMetricItem(
                      'Accuracy',
                      '${backtest.accuracy.toStringAsFixed(1)}%',
                    ),
                  ),
                  Expanded(
                    child: _buildMetricItem(
                      'Predictions',
                      '${backtest.totalPredictions}',
                    ),
                  ),
                  Expanded(
                    child: _buildMetricItem(
                      'Sharpe Ratio',
                      backtest.sharpeRatio.toStringAsFixed(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Xóa backtest?'),
                          content: const Text('Bạn chắc chắn muốn xóa?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Hủy'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Xóa'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed == true) {
                        await ref
                            .read(deleteBacktestProvider(backtest.id).future);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Đã xóa backtest'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
                    child: const Text('Xóa'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBacktestForm(List<Stock> stockList) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stock selector
          const Text('Chọn cổ phiếu:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: _selectedSymbol.isEmpty ? null : _selectedSymbol,
            hint: const Text('Chọn mã cổ phiếu'),
            isExpanded: true,
            items: stockList
                .map((stock) => DropdownMenuItem(
                      value: stock.symbol,
                      child: Text(stock.symbol),
                    ))
                .toList(),
            onChanged: (value) {
              setState(() => _selectedSymbol = value ?? '');
            },
          ),
          const SizedBox(height: 24),

          // Strategy selector
          const Text('Chiến lược:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Column(
            children: ['RSI', 'MACD', 'BOLLINGER', 'COMBINED']
                .map(
                  (strategy) => RadioListTile(
                    value: strategy,
                    groupValue: _selectedStrategy,
                    title: Text(strategy),
                    onChanged: (value) {
                      setState(() => _selectedStrategy = value ?? 'COMBINED');
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),

          // Date range selector
          const Text('Khoảng thời gian:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Column(
            children: [30, 60, 90, 180, 365]
                .map(
                  (days) => RadioListTile(
                    value: days,
                    groupValue: _selectedDays,
                    title: Text(
                      '$days ngày',
                      style: const TextStyle(fontSize: 14),
                    ),
                    onChanged: (value) {
                      setState(() => _selectedDays = value ?? 90);
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 32),

          // Run button
          SizedBox(
            width: double.infinity,
            child: Consumer(
              builder: (context, watch, _) {
                return ElevatedButton.icon(
                  onPressed: _selectedSymbol.isEmpty
                      ? null
                      : () => _runBacktest(),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Chạy Backtest'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _runBacktest() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        title: Text('Đang chạy backtest...'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Vui lòng chờ'),
          ],
        ),
      ),
    );

    try {
      final result = await ref.read(
        runBacktestProvider(
          (
            symbol: _selectedSymbol,
            days: _selectedDays,
            strategy: _selectedStrategy,
          ),
        ).future,
      );

      if (!context.mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Save result
      await ref.read(saveBacktestProvider(result).future);

      if (!context.mounted) return;
      _showBacktestDetails(result);
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  void _showBacktestDetails(BacktestResult backtest) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${backtest.symbol} - ${backtest.strategy}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Key metrics
              _buildDetailMetric('Accuracy', '${backtest.accuracy.toStringAsFixed(1)}%'),
              _buildDetailMetric('Total Profit', '${backtest.totalProfit.toStringAsFixed(2)}%'),
              _buildDetailMetric('Profit per trade', '${backtest.profitPercent.toStringAsFixed(2)}%'),
              _buildDetailMetric('Sharpe Ratio', backtest.sharpeRatio.toStringAsFixed(3)),
              _buildDetailMetric('Max Drawdown', '${backtest.maxDrawdown.toStringAsFixed(2)}%'),
              _buildDetailMetric('Correct predictions', '${backtest.correctPredictions}/${backtest.totalPredictions}'),

              const SizedBox(height: 24),
              const Text('Chi tiết dự đoán:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              // Predictions list
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: min(backtest.predictions.length, 10),
                itemBuilder: (context, index) {
                  final pred = backtest.predictions[index];
                  final isCorrect = pred.isProfitable;

                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isCorrect ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        pred.signal[0],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      DateFormat('dd/MM').format(pred.predictionDate),
                    ),
                    subtitle: Text(
                      '${pred.profitPercent > 0 ? '+' : ''}${pred.profitPercent.toStringAsFixed(2)}%',
                    ),
                    trailing: Text(
                      pred.confidence.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
