import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/watchlist.dart';
import '../providers/stock_providers.dart';
import '../providers/auth_provider.dart';
import '../providers/watchlist_provider.dart';
import 'stock_detail_screen.dart';
import 'portfolio_screen.dart';
import 'watchlist_screen.dart';
import 'login_screen.dart';
import 'screener_screen.dart';
import 'comparison_screen.dart';
import 'backtesting_screen.dart';
import 'social_feed_screen.dart';

class StockListScreen extends ConsumerStatefulWidget {
  const StockListScreen({super.key});

  @override
  ConsumerState<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends ConsumerState<StockListScreen> {
  String _searchQuery = '';
  String _filterMode = 'all'; // 'all', 'watchlist', 'gainers', 'losers'

  @override
  Widget build(BuildContext context) {
    final stocksStream = ref.watch(vn30StocksStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Stock Prophet VN',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Lọc cổ phiếu',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ScreenerScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.compare),
            tooltip: 'So sánh cổ phiếu',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ComparisonScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.trending_up),
            tooltip: 'Backtest',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BacktestingScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'Cộng đồng',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SocialFeedScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.bookmark),
            tooltip: 'Danh sách theo dõi',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WatchlistScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Danh mục',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PortfolioScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(vn30StocksProvider);
            },
          ),
          // User menu
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                _handleLogout(context, ref);
              } else if (value == 'profile') {
                // Navigate to profile screen
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline),
                    SizedBox(width: 10),
                    Text('Hồ sơ'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 10),
                    Text('Đăng xuất'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm kiếm mã cổ phiếu...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                _buildFilterChip('Tất cả', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Danh sách theo dõi', 'watchlist'),
                const SizedBox(width: 8),
                _buildFilterChip('Tăng giá mạnh', 'gainers'),
                const SizedBox(width: 8),
                _buildFilterChip('Giảm giá mạnh', 'losers'),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Stock List
          Expanded(
            child: stocksStream.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Lỗi: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(vn30StocksProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
              data: (stocks) {
                // Filter stocks
                var filteredStocks = stocks;
                
                // Apply search filter
                if (_searchQuery.isNotEmpty) {
                  filteredStocks = filteredStocks.where((stock) {
                    return stock.symbol.toLowerCase().contains(_searchQuery) ||
                           stock.name.toLowerCase().contains(_searchQuery);
                  }).toList();
                }
                
                // Apply category filter
                switch (_filterMode) {
                  case 'gainers':
                    filteredStocks = filteredStocks
                        .where((stock) => stock.changePercent > 0)
                        .toList();
                    filteredStocks.sort((a, b) => b.changePercent.compareTo(a.changePercent));
                    break;
                  case 'losers':
                    filteredStocks = filteredStocks
                        .where((stock) => stock.changePercent < 0)
                        .toList();
                    filteredStocks.sort((a, b) => a.changePercent.compareTo(b.changePercent));
                    break;
                }
                
                if (filteredStocks.isEmpty) {
                  return const Center(
                    child: Text('Không tìm thấy kết quả'),
                  );
                }
                
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(vn30StocksProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredStocks.length,
                    itemBuilder: (context, index) {
                      final stock = filteredStocks[index];
                      final watchlistCheck = ref.watch(isInWatchlistProvider(stock.symbol));
                      final isInWatchlist = watchlistCheck.maybeWhen(
                        data: (data) => data,
                        orElse: () => false,
                      );
              
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                elevation: 2,
                child: ListTile(
                  leading: Stack(
                    children: [
                      CircleAvatar(
                        backgroundColor: stock.isPositive ? Colors.green : Colors.red,
                        child: Text(
                          stock.symbol.substring(0, 2),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isInWatchlist)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                            child: const Icon(
                              Icons.star,
                              size: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(
                    stock.symbol,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    stock.name,
                    style: TextStyle(color: Colors.grey.shade600),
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
                  onLongPress: () async {
                    if (isInWatchlist) {
                      await ref.read(removeFromDefaultWatchlistProvider(stock.symbol).future);
                      ref.invalidate(defaultWatchlistProvider);
                    } else {
                      await ref.read(addToDefaultWatchlistProvider(
                        WatchlistItem(
                          symbol: stock.symbol,
                          name: stock.name,
                          addedAt: DateTime.now(),
                        ),
                      ).future);
                      ref.invalidate(defaultWatchlistProvider);
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isInWatchlist
                            ? 'Đã xóa ${stock.symbol} khỏi danh sách theo dõi'
                            : 'Đã thêm ${stock.symbol} vào danh sách theo dõi',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String filterMode) {
    final isSelected = _filterMode == filterMode;
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterMode = filterMode;
        });
      },
      backgroundColor: isSelected ? Colors.blue.withValues(alpha: 0.2) : null,
      selectedColor: Colors.blue.withValues(alpha: 0.3),
      checkmarkColor: Colors.blue,
    );
  }

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).signOut();
      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }
}
