import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/stock_screener.dart';
import '../providers/screener_provider.dart';
import 'stock_detail_screen.dart';

class ScreenerScreen extends ConsumerStatefulWidget {
  const ScreenerScreen({super.key});

  @override
  ConsumerState<ScreenerScreen> createState() => _ScreenerScreenState();
}

class _ScreenerScreenState extends ConsumerState<ScreenerScreen> {
  String _selectedScreenerId = 'screener_gainers';

  @override
  Widget build(BuildContext context) {
    final screeners = ref.watch(screenersProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Lọc cổ phiếu'),
          elevation: 0,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Các bộ lọc'),
              Tab(text: 'Kết quả'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Tạo bộ lọc mới',
              onPressed: () {
                _showCreateScreenerDialog(context);
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            // Screeners list tab
            screeners.when(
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
              data: (screenersList) => _buildScreenersList(screenersList),
            ),
            // Results tab
            _buildResultsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenersList(List<ScreenerFilter> screeners) {
    if (screeners.isEmpty) {
      return const Center(
        child: Text('Chưa có bộ lọc nào'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: screeners.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final screener = screeners[index];
        final isSelected = _selectedScreenerId == screener.id;

        return InkWell(
          onTap: () {
            setState(() {
              _selectedScreenerId = screener.id;
            });
            ref.read(selectedScreenerProvider.notifier).state = screener.id;
          },
          child: Container(
            color: isSelected ? Colors.blue.withOpacity(0.1) : null,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            screener.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (screener.description != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                screener.description!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.check_circle, color: Colors.blue),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (screener.minPrice != null)
                        _buildFilterTag(
                          'Giá tối thiểu: ${screener.minPrice?.toStringAsFixed(0)}đ',
                        ),
                      if (screener.maxPrice != null)
                        _buildFilterTag(
                          'Giá tối đa: ${screener.maxPrice?.toStringAsFixed(0)}đ',
                        ),
                      if (screener.minChange != null)
                        _buildFilterTag(
                          'Tăng ≥ ${screener.minChange?.toStringAsFixed(2)}%',
                        ),
                      if (screener.maxChange != null)
                        _buildFilterTag(
                          'Giảm ≤ ${screener.maxChange?.toStringAsFixed(2)}%',
                        ),
                      if (screener.minVolume != null)
                        _buildFilterTag(
                          'KL ≥ ${(screener.minVolume! / 1000000).toStringAsFixed(1)}M',
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11),
      ),
    );
  }

  Widget _buildResultsTab() {
    final filteredStocks = ref.watch(filteredStocksStreamProvider);

    return filteredStocks.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Lỗi: $error'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref.invalidate(filteredStocksStreamProvider);
              },
              child: const Text('Thử lại'),
            ),
          ],
        ),
      ),
      data: (stocks) {
        if (stocks.isEmpty) {
          return const Center(
            child: Text('Không có cổ phiếu phù hợp'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: stocks.length,
          itemBuilder: (context, index) {
            final stock = stocks[index];

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              elevation: 2,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: stock.isPositive ? Colors.green : Colors.red,
                  child: Text(
                    stock.symbol.substring(0, 2),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  stock.symbol,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  stock.name,
                  style: TextStyle(color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      NumberFormat('#,###').format(stock.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: stock.isPositive ? Colors.green : Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${stock.isPositive ? '+' : ''}${stock.changePercent.toStringAsFixed(2)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StockDetailScreen(symbol: stock.symbol),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateScreenerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    double? minPrice;
    double? maxPrice;
    double? minChange;
    double? maxChange;
    double? minVolume;
    String sortBy = 'symbol';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tạo bộ lọc mới'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Tên bộ lọc',
                    hintText: 'Ví dụ: Cổ phiếu tăng mạnh',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả (tùy chọn)',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                const Divider(),
                const Text('Tiêu chí lọc:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildPriceRangeInput(
                  label: 'Giá tối thiểu (đ)',
                  onChanged: (value) => minPrice = value,
                ),
                _buildPriceRangeInput(
                  label: 'Giá tối đa (đ)',
                  onChanged: (value) => maxPrice = value,
                ),
                _buildPriceRangeInput(
                  label: 'Mức tăng tối thiểu (%)',
                  onChanged: (value) => minChange = value,
                ),
                _buildPriceRangeInput(
                  label: 'Mức giảm tối đa (%)',
                  onChanged: (value) => maxChange = value,
                ),
                _buildPriceRangeInput(
                  label: 'Khối lượng tối thiểu',
                  onChanged: (value) => minVolume = value,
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
                    const SnackBar(content: Text('Vui lòng nhập tên bộ lọc')),
                  );
                  return;
                }

                final screener = ScreenerFilter(
                  id: 'screener_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameController.text,
                  description: descriptionController.text.isNotEmpty
                      ? descriptionController.text
                      : null,
                  minPrice: minPrice,
                  maxPrice: maxPrice,
                  minChange: minChange,
                  maxChange: maxChange,
                  minVolume: minVolume,
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                );

                final result =
                    await ref.read(saveScreenerProvider(screener).future);
                if (!context.mounted) return;

                if (result) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã tạo bộ lọc thành công'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lỗi khi tạo bộ lọc')),
                  );
                }
              },
              child: const Text('Tạo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRangeInput({
    required String label,
    required Function(double?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (value) {
          onChanged(value.isEmpty ? null : double.tryParse(value));
        },
      ),
    );
  }
}
