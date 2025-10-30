import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/stock.dart';
import '../models/watchlist.dart';
import '../providers/watchlist_provider.dart';
import '../providers/stock_providers.dart';
import 'stock_detail_screen.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  String _sortBy = 'symbol'; // 'symbol', 'price', 'change', 'date'
  bool _sortAscending = true;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final defaultWatchlist = ref.watch(defaultWatchlistProvider);
    final stocks = ref.watch(vn30StocksStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Danh sách theo dõi'),
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() => _sortBy = value);
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'symbol',
                child: Row(
                  children: [
                    Icon(Icons.sort_by_alpha),
                    SizedBox(width: 8),
                    Text('Mã cổ phiếu'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'price',
                child: Row(
                  children: [
                    Icon(Icons.attach_money),
                    SizedBox(width: 8),
                    Text('Giá'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'change',
                child: Row(
                  children: [
                    Icon(Icons.trending_up),
                    SizedBox(width: 8),
                    Text('Thay đổi'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'date',
                child: Row(
                  children: [
                    Icon(Icons.calendar_today),
                    SizedBox(width: 8),
                    Text('Ngày thêm'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
            onPressed: () {
              setState(() => _sortAscending = !_sortAscending);
            },
          ),
        ],
      ),
      body: defaultWatchlist.when(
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
                  ref.invalidate(defaultWatchlistProvider);
                },
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (watchlist) => Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm trong danh sách...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = value.toLowerCase());
                },
              ),
            ),

            // Watchlist summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      'Tổng cổ phiếu',
                      '${watchlist.itemCount}',
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard(
                      'Được tạo',
                      DateFormat('dd/MM/yy').format(watchlist.createdAt),
                      Colors.green,
                    ),
                  ),
                ],
              ),
            ),

            // Watchlist items
            Expanded(
              child: watchlist.items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bookmark_outline,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Danh sách theo dõi trống',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Thêm cổ phiếu vào danh sách từ màn hình danh sách',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : stocks.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      error: (error, stack) => Center(
                        child: Text('Lỗi tải dữ liệu: $error'),
                      ),
                      data: (stockList) => _buildWatchlistView(
                        watchlist,
                        stockList,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchlistView(Watchlist watchlist, List<Stock> allStocks) {
    // Filter and sort items
    var items = watchlist.items;

    if (_searchQuery.isNotEmpty) {
      items = items
          .where((i) =>
              i.symbol.toLowerCase().contains(_searchQuery) ||
              i.name.toLowerCase().contains(_searchQuery))
          .toList();
    }

    // Sort items
    switch (_sortBy) {
      case 'symbol':
        items.sort((a, b) => _sortAscending
            ? a.symbol.compareTo(b.symbol)
            : b.symbol.compareTo(a.symbol));
        break;
      case 'price':
        items.sort((a, b) {
          final stockA = allStocks.firstWhere(
            (s) => s.symbol == a.symbol,
            orElse: () => Stock(
              symbol: a.symbol,
              name: a.name,
              price: 0,
              change: 0,
              changePercent: 0,
              volume: 0,
              lastUpdate: DateTime.now(),
            ),
          );
          final stockB = allStocks.firstWhere(
            (s) => s.symbol == b.symbol,
            orElse: () => Stock(
              symbol: b.symbol,
              name: b.name,
              price: 0,
              change: 0,
              changePercent: 0,
              volume: 0,
              lastUpdate: DateTime.now(),
            ),
          );
          return _sortAscending
              ? stockA.price.compareTo(stockB.price)
              : stockB.price.compareTo(stockA.price);
        });
        break;
      case 'change':
        items.sort((a, b) {
          final stockA = allStocks.firstWhere(
            (s) => s.symbol == a.symbol,
            orElse: () => Stock(
              symbol: a.symbol,
              name: a.name,
              price: 0,
              change: 0,
              changePercent: 0,
              volume: 0,
              lastUpdate: DateTime.now(),
            ),
          );
          final stockB = allStocks.firstWhere(
            (s) => s.symbol == b.symbol,
            orElse: () => Stock(
              symbol: b.symbol,
              name: b.name,
              price: 0,
              change: 0,
              changePercent: 0,
              volume: 0,
              lastUpdate: DateTime.now(),
            ),
          );
          return _sortAscending
              ? stockA.changePercent.compareTo(stockB.changePercent)
              : stockB.changePercent.compareTo(stockA.changePercent);
        });
        break;
      case 'date':
        items.sort((a, b) => _sortAscending
            ? a.addedAt.compareTo(b.addedAt)
            : b.addedAt.compareTo(a.addedAt));
        break;
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];
        final stock = allStocks.firstWhere(
          (s) => s.symbol == item.symbol,
          orElse: () => Stock(
            symbol: item.symbol,
            name: item.name,
            price: 0,
            change: 0,
            changePercent: 0,
            volume: 0,
            lastUpdate: DateTime.now(),
          ),
        );

        final isPositive = stock.changePercent >= 0;
        final changeColor = isPositive ? Colors.green : Colors.red;

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StockDetailScreen(symbol: stock.symbol),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                // Left: Symbol and name
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stock.symbol,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        stock.name,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.targetPrice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Mục tiêu: ${item.targetPrice?.toStringAsFixed(0)}đ',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Right: Price and change
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${stock.price.toStringAsFixed(0)}đ',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                            color: changeColor,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${isPositive ? '+' : ''}${stock.changePercent.toStringAsFixed(2)}%',
                            style: TextStyle(
                              color: changeColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Remove button
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'remove') {
                      final success = await ref
                          .read(removeFromDefaultWatchlistProvider(stock.symbol).future);
                      if (success && mounted) {
                        ref.invalidate(defaultWatchlistProvider);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Đã xóa ${stock.symbol} khỏi danh sách'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    }
                  },
                  itemBuilder: (context) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'remove',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'Xóa khỏi danh sách',
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
