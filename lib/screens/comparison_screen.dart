import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/stock_comparison.dart';
import '../providers/comparison_provider.dart';
import '../providers/stock_providers.dart';
import '../services/comparison_service.dart';

class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key});

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  String? _selectedComparisonId;

  @override
  Widget build(BuildContext context) {
    final comparisons = ref.watch(comparisonsProvider);
    final stocks = ref.watch(vn30StocksStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('So sánh cổ phiếu'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Tạo so sánh mới',
            onPressed: () => _showCreateComparisonDialog(),
          ),
        ],
      ),
      body: comparisons.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Lỗi: $error'),
            ],
          ),
        ),
        data: (comparisonsList) {
          if (comparisonsList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.compare, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text('Chưa có so sánh nào'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateComparisonDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tạo so sánh mới'),
                  ),
                ],
              ),
            );
          }

          final selectedComparison = _selectedComparisonId != null
              ? comparisonsList.firstWhere(
                  (c) => c.id == _selectedComparisonId,
                  orElse: () => comparisonsList.first,
                )
              : comparisonsList.first;

          return Column(
            children: [
              // Comparisons list
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: List.generate(
                    comparisonsList.length,
                    (index) {
                      final comparison = comparisonsList[index];
                      final isSelected =
                          _selectedComparisonId == comparison.id ||
                              (index == 0 && _selectedComparisonId == null);

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(comparison.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedComparisonId = comparison.id;
                            });
                          },
                          onDeleted: () async {
                            final result = await ref
                                .read(deleteComparisonProvider(comparison.id)
                                    .future);
                            if (!context.mounted) return;
                            if (result) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Đã xóa so sánh thành công'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              const Divider(height: 1),
              // Comparison details
              Expanded(
                child: stocks.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stack) => Center(child: Text('Lỗi: $error')),
                  data: (stockList) {
                    final metrics = ComparisonService.getComparisonMetrics(
                      stockList,
                      selectedComparison.symbols,
                    );

                    if (metrics.isEmpty) {
                      return const Center(
                        child: Text('Chưa có cổ phiếu trong so sánh'),
                      );
                    }

                    return _buildComparisonTable(metrics);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildComparisonTable(List<ComparisonMetrics> metrics) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Header row
          _buildMetricsRow(
            isHeader: true,
            symbol: 'Chỉ số',
            price: 'Giá',
            change: 'Thay đổi',
            changePercent: '%',
            volume: 'KL GD',
          ),
          // Data rows
          ...List.generate(metrics.length, (index) {
            final metric = metrics[index];
            final isPositive = metric.changePercent >= 0;

            return Column(
              children: [
                InkWell(
                  onTap: () {
                    // Navigate to stock detail
                  },
                  child: _buildMetricsRow(
                    isHeader: false,
                    symbol: metric.symbol,
                    price: NumberFormat('#,###').format(metric.price),
                    change: '${isPositive ? '+' : ''}${metric.change.toStringAsFixed(2)}đ',
                    changePercent:
                        '${isPositive ? '+' : ''}${metric.changePercent.toStringAsFixed(2)}%',
                    volume: '${(metric.volume / 1000000).toStringAsFixed(1)}M',
                    backgroundColor:
                        isPositive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                  ),
                ),
                const Divider(height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMetricsRow({
    required bool isHeader,
    required String symbol,
    required String price,
    required String change,
    required String changePercent,
    required String volume,
    Color? backgroundColor,
  }) {
    final textStyle = isHeader
        ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)
        : const TextStyle(fontSize: 13);

    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(symbol, style: textStyle),
          ),
          Expanded(
            flex: 2,
            child: Text(price, style: textStyle, textAlign: TextAlign.end),
          ),
          Expanded(
            flex: 2,
            child: Text(change, style: textStyle, textAlign: TextAlign.end),
          ),
          Expanded(
            flex: 2,
            child: Text(changePercent, style: textStyle, textAlign: TextAlign.end),
          ),
          Expanded(
            flex: 2,
            child: Text(volume, style: textStyle, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  void _showCreateComparisonDialog() {
    final nameController = TextEditingController();
    final stocks = ref.read(vn30StocksProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tạo so sánh mới'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên so sánh',
                  hintText: 'Ví dụ: So sánh FPT và MWG',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Chọn cổ phiếu để so sánh:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              stocks.when(
                loading: () =>
                    const CircularProgressIndicator(),
                error: (error, stack) => Text('Lỗi: $error'),
                data: (stockList) => SizedBox(
                  height: 200,
                  child: ListView(
                    children: List.generate(
                      stockList.length,
                      (index) {
                        final stock = stockList[index];
                        return CheckboxListTile(
                          value: false,
                          title: Text(stock.symbol),
                          subtitle: Text(stock.name),
                          onChanged: (value) {
                            // Update selection
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Vui lòng nhập tên so sánh')),
                );
                return;
              }

              final comparison = StockComparison(
                id: 'comp_${DateTime.now().millisecondsSinceEpoch}',
                name: nameController.text,
                symbols: [],
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              final result = await ref
                  .read(createComparisonProvider(comparison).future);
              if (!context.mounted) return;

              if (result) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã tạo so sánh thành công'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Tạo'),
          ),
        ],
      ),
    );
  }
}
