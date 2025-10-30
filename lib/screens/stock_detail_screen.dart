import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/stock_providers.dart';
import '../widgets/technical_indicators_widget.dart';
import '../widgets/factor_scores_widget.dart';
import '../widgets/ai_prediction_widget.dart';
import '../widgets/candlestick_chart.dart';
import '../models/timeframe.dart';
import '../providers/alerts_provider.dart';
import '../models/alert_rule.dart';
import '../widgets/news_list_widget.dart';
import '../widgets/comments_section_widget.dart';
import '../services/notification_service.dart';
import '../providers/portfolio_provider.dart';

class StockDetailScreen extends ConsumerWidget {
  final String symbol;

  const StockDetailScreen({super.key, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stockAsync = ref.watch(stockDetailProvider(symbol));
    final priceHistoryAsync = ref.watch(stockPriceHistoryProvider(symbol));

    // Listen for stock updates to trigger alert evaluations as a side-effect
    ref.listen(stockDetailProvider(symbol), (_, next) {
      if (next.hasValue) {
        final stock = next.value;
        if (stock != null) {
          final notifier = ref.read(alertsProvider(stock.symbol).notifier);
          final triggered = notifier.evaluate(stock);
          if (triggered.isNotEmpty && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Cảnh báo: ${stock.symbol} đạt điều kiện (${triggered.length})')),
            );
            NotificationService.show(
              title: 'Cảnh báo ${stock.symbol}',
              body: '${triggered.length} điều kiện đã đạt',
            );
            for (final r in triggered) {
              notifier.markTriggered(r.id);
            }
          }
        }
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(symbol),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(stockDetailProvider(symbol));
              ref.invalidate(stockPriceHistoryProvider(symbol));
            },
          ),
        ],
      ),
      body: stockAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Lỗi tải dữ liệu: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(stockDetailProvider(symbol)),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (stock) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stock Info Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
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
                                stock?.symbol ?? symbol,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                stock?.name ?? '',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                NumberFormat('#,###').format(stock?.price ?? 0),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: (stock?.isPositive ?? false) ? Colors.green : Colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${(stock?.isPositive ?? false) ? '+' : ''}${(stock?.changePercent ?? 0).toStringAsFixed(2)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _AlertsRow(symbol: stock?.symbol ?? symbol),
                      const SizedBox(height: 8),
                      _AddToPortfolioRow(symbol: stock?.symbol ?? symbol, currentPrice: stock?.price ?? 0),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Khối lượng'),
                              Text(
                                NumberFormat('#,###').format(stock?.volume ?? 0),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Thay đổi'),
                              Text(
                                '${(stock?.change ?? 0) >= 0 ? '+' : ''}${NumberFormat('#,###').format(stock?.change ?? 0)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: (stock?.isPositive ?? false) ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Chart Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (() {
                          final tf = ref.watch(selectedTimeframeProvider);
                          final isIntra = tf == Timeframe.i1 || tf == Timeframe.i5 || tf == Timeframe.i15;
                          return isIntra ? 'Biểu đồ intraday' : 'Biểu đồ giá';
                        })(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Timeframe selector
                      _TimeframeSelector(),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 350,
                        child: priceHistoryAsync.when(
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (error, stack) => Center(child: Text('Lỗi: $error')),
                          data: (prices) {
                            final tf = ref.watch(selectedTimeframeProvider);
                            final isIntra = tf.isIntraday;
                            return CandlestickChart(
                              prices: prices,
                              symbol: symbol,
                              isIntraday: isIntra,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Factor Scores
              FactorScoresWidget(symbol: symbol),
              
              const SizedBox(height: 16),
              
              // Technical Analysis
              TechnicalIndicatorsWidget(symbol: symbol),
              
              const SizedBox(height: 16),
              
              // AI Prediction
              AIPredictionWidget(symbol: symbol),

              const SizedBox(height: 16),

              // News List
              NewsListWidget(symbol: symbol),

              const SizedBox(height: 16),

              // Comments Section
              SizedBox(
                height: 400,
                child: CommentsSectionWidget(symbol: symbol),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _AlertsRow extends ConsumerWidget {
  final String symbol;
  const _AlertsRow({required this.symbol});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(alertsProvider(symbol));
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: () => _showAddAlertSheet(context, ref),
          icon: const Icon(Icons.add_alert),
          label: const Text('Cảnh báo giá'),
        ),
        const SizedBox(width: 8),
        if (rules.isNotEmpty)
          Text('${rules.length} cảnh báo', style: TextStyle(color: Colors.grey.shade600)),
      ],
    );
  }

  void _showAddAlertSheet(BuildContext context, WidgetRef ref) {
    final type = ValueNotifier<AlertType>(AlertType.priceAbove);
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Thêm cảnh báo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              DropdownButton<AlertType>(
                value: type.value,
                items: const [
                  DropdownMenuItem(value: AlertType.priceAbove, child: Text('Giá ≥ (VND)')),
                  DropdownMenuItem(value: AlertType.priceBelow, child: Text('Giá ≤ (VND)')),
                  DropdownMenuItem(value: AlertType.changeUp, child: Text('Tăng % ≥')),
                  DropdownMenuItem(value: AlertType.changeDown, child: Text('Giảm % ≥')),
                ],
                onChanged: (v) { if (v != null) type.value = v; },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Giá trị (VD: 100000 hoặc 5)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final val = double.tryParse(controller.text);
                        if (val == null) { Navigator.pop(context); return; }
                        await ref.read(alertsProvider(symbol).notifier).addAlert(type: type.value, value: val);
                        if (context.mounted) Navigator.pop(context);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã thêm cảnh báo')));
                        }
                      },
                      child: const Text('Lưu'),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }
}

class _AddToPortfolioRow extends ConsumerWidget {
  final String symbol;
  final double currentPrice;
  const _AddToPortfolioRow({required this.symbol, required this.currentPrice});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: () => _showAdd(context, ref),
          icon: const Icon(Icons.playlist_add),
          label: const Text('Thêm vào danh mục'),
        ),
      ],
    );
  }

  void _showAdd(BuildContext context, WidgetRef ref) {
    final qtyCtrl = TextEditingController();
    final priceCtrl = TextEditingController(text: currentPrice.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Thêm $symbol'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: qtyCtrl, decoration: const InputDecoration(hintText: 'Số lượng'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 8),
            TextField(controller: priceCtrl, decoration: const InputDecoration(hintText: 'Giá mua (VND)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              final q = double.tryParse(qtyCtrl.text) ?? 0;
              final p = double.tryParse(priceCtrl.text) ?? currentPrice;
              if (q > 0 && p > 0) {
                await ref.read(portfolioProvider.notifier).addOrUpdate(symbol, q, p);
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }
}

class _TimeframeSelector extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedTimeframeProvider);
    return Wrap(
      spacing: 8,
      children: TimeframeX.valuesOrdered.map((tf) {
        return ChoiceChip(
          label: Text(tf.label),
          selected: selected == tf,
          onSelected: (v) {
            if (v) {
              ref.read(selectedTimeframeProvider.notifier).state = tf;
            }
          },
        );
      }).toList(),
    );
  }
}
