import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/social.dart';
import '../providers/social_provider.dart';
import '../providers/auth_provider.dart';

class SocialFeedScreen extends ConsumerStatefulWidget {
  const SocialFeedScreen({super.key});

  @override
  ConsumerState<SocialFeedScreen> createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends ConsumerState<SocialFeedScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cộng đồng'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Danh sách chia sẻ'),
            Tab(text: 'Của bạn'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Feed tab
          _buildFeedTab(),
          // My shares tab
          _buildMySharesTab(),
        ],
      ),
    );
  }

  Widget _buildFeedTab() {
    final sharesAsync = ref.watch(sharedPortfoliosProvider);

    return sharesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Lỗi: $error')),
      data: (shares) {
        if (shares.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.share, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                const Text('Chưa có danh mục chia sẻ'),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: shares.length,
          itemBuilder: (context, index) {
            final share = shares[index];
            return _buildShareCard(context, share);
          },
        );
      },
    );
  }

  Widget _buildMySharesTab() {
    final authState = ref.watch(authProvider);
    if (authState.user == null) {
      return const Center(child: Text('Vui lòng đăng nhập'));
    }

    final sharesAsync = ref.watch(userSharesProvider(authState.user!.id));

    return sharesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Lỗi: $error')),
      data: (shares) {
        if (shares.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.folder_open, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                const Text('Bạn chưa chia sẻ danh mục nào'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    // TODO: Navigate to portfolio and share
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Chia sẻ danh mục'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: shares.length,
          itemBuilder: (context, index) {
            final share = shares[index];
            return _buildShareCard(context, share);
          },
        );
      },
    );
  }

  Widget _buildShareCard(BuildContext context, PortfolioShare share) {
    final authState = ref.watch(authProvider);
    final isLiked = authState.user != null &&
        share.likedBy.contains(authState.user!.id);
    final isOwner = authState.user?.id == share.userId;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: share.userAvatar.isNotEmpty
                      ? NetworkImage(share.userAvatar)
                      : null,
                  child: share.userAvatar.isEmpty
                      ? Text(share.userName[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        share.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('dd/MM/yyyy').format(share.createdAt),
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                if (isOwner)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'delete') {
                        _deleteShare(share.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Xóa'),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Title and description
            Text(
              share.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (share.description != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  share.description!,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 12),

            // Portfolio stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatColumn(
                  'Giá trị',
                  '${share.totalValue.toStringAsFixed(0)}đ',
                ),
                _buildStatColumn(
                  'Lợi nhuận',
                  '${share.totalProfit.toStringAsFixed(0)}đ',
                ),
                _buildStatColumn(
                  'Tỷ suất',
                  '${share.profitPercent.toStringAsFixed(2)}%',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Holdings preview
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  share.items.length < 3 ? share.items.length : 3,
                  (index) {
                    final item = share.items[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text('${item.symbol} x${item.quantity}'),
                        avatar: CircleAvatar(
                          child: Text(item.symbol.substring(0, 1)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Actions
            Row(
              children: [
                // Like button
                if (authState.user != null)
                  TextButton.icon(
                    onPressed: () async {
                      if (isLiked) {
                        await ref.read(unlikeShareProvider(share.id).future);
                      } else {
                        await ref.read(likeShareProvider(share.id).future);
                      }
                    },
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? Colors.red : Colors.grey,
                    ),
                    label: Text('${share.likes}'),
                  ),
                const Spacer(),
                // View count
                Row(
                  children: [
                    const Icon(Icons.visibility, size: 18, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${share.views}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                // Share button
                IconButton(
                  onPressed: () {
                    Share.share(
                      'Xem danh mục đầu tư "${share.title}" của ${share.userName}!\n'
                      'Lợi nhuận: ${share.profitPercent.toStringAsFixed(2)}%\n'
                      'App: Stock Prophet VN',
                    );
                  },
                  icon: const Icon(Icons.share, color: Colors.blue),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ],
    );
  }

  void _deleteShare(String shareId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa danh mục chia sẻ?'),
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
      await ref.read(deleteShareProvider(shareId).future);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa danh mục chia sẻ'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
}
