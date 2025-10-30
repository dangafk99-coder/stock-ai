import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/portfolio_provider.dart';
import 'package:flutter/services.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holdings = ref.watch(portfolioProvider);
    final metrics = ref.watch(portfolioMetricsProvider) as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Danh mục'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Xuất CSV',
            onPressed: () => _exportCsv(context, ref),
          ),
        ],
      ), 
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _SummaryCard(metrics: metrics),
            const SizedBox(height: 8),
            Expanded(
              child: holdings.isEmpty
                  ? const Center(child: Text('Chưa có mã nào trong danh mục'))
                  : ListView.separated(
                      itemCount: holdings.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final h = holdings[i];
                        final mv = (metrics['prices']?[h.symbol] ?? 0) * h.quantity;
                        final cost = h.averageCost * h.quantity;
                        final pnl = mv - cost;
                        final color = pnl >= 0 ? Colors.green : Colors.red;
                        return ListTile(
                          title: Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('SL: ${h.quantity} • Giá vốn: ${NumberFormat('#,###').format(h.averageCost)}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(NumberFormat('#,###').format(mv), style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                '${pnl >= 0 ? '+' : ''}${NumberFormat('#,###').format(pnl)}',
                                style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          onLongPress: () => _showEditHolding(context, ref, h.symbol, h.quantity, h.averageCost),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddHolding(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddHolding(BuildContext context, WidgetRef ref) {
    final symbolCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thêm mã vào danh mục'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: symbolCtrl, decoration: const InputDecoration(hintText: 'Mã (VD: FPT)'), textCapitalization: TextCapitalization.characters),
            const SizedBox(height: 8),
            TextField(controller: qtyCtrl, decoration: const InputDecoration(hintText: 'Số lượng'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 8),
            TextField(controller: priceCtrl, decoration: const InputDecoration(hintText: 'Giá vốn (VND)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              final s = symbolCtrl.text.trim().toUpperCase();
              final q = double.tryParse(qtyCtrl.text) ?? 0;
              final p = double.tryParse(priceCtrl.text) ?? 0;
              if (s.isNotEmpty && q > 0 && p > 0) {
                await ref.read(portfolioProvider.notifier).addOrUpdate(s, q, p);
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showEditHolding(BuildContext context, WidgetRef ref, String symbol, double qty, double price) {
    final qtyCtrl = TextEditingController(text: qty.toString());
    final priceCtrl = TextEditingController(text: price.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sửa $symbol'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: qtyCtrl, decoration: const InputDecoration(hintText: 'Số lượng'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 8),
            TextField(controller: priceCtrl, decoration: const InputDecoration(hintText: 'Giá vốn (VND)'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(portfolioProvider.notifier).remove(symbol);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              final q = double.tryParse(qtyCtrl.text) ?? qty;
              final p = double.tryParse(priceCtrl.text) ?? price;
              await ref.read(portfolioProvider.notifier).edit(symbol, q, p);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final Map<String, dynamic> metrics;
  const _SummaryCard({required this.metrics});
  @override
  Widget build(BuildContext context) {
    final mv = (metrics['marketValue'] as num).toDouble();
    final cost = (metrics['cost'] as num).toDouble();
    final pnl = (metrics['pnl'] as num).toDouble();
    final pnlPct = (metrics['pnlPct'] as num).toDouble();
    final color = pnl >= 0 ? Colors.green : Colors.red;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _kv('Giá trị', NumberFormat('#,###').format(mv)),
            _kv('Vốn', NumberFormat('#,###').format(cost)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Lãi/Lỗ'),
                Text(
                  '${pnl >= 0 ? '+' : ''}${NumberFormat('#,###').format(pnl)} (${(pnlPct * 100).toStringAsFixed(2)}%)',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: TextStyle(color: Colors.grey.shade600)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

extension on PortfolioScreen {
  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    final holdings = ref.read(portfolioProvider);
    final buffer = StringBuffer();
    buffer.writeln('symbol,quantity,averageCost');
    for (final h in holdings) {
      buffer.writeln('${h.symbol},${h.quantity},${h.averageCost}');
    }
    final csv = buffer.toString();
    await Clipboard.setData(ClipboardData(text: csv));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã sao chép CSV vào clipboard')),
      );
    }
  }
}
