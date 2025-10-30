import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/stock_events.dart';
import '../providers/events_provider.dart';

class EventsTimelineWidget extends ConsumerWidget {
  final String symbol;
  final bool showUpcomingOnly;

  const EventsTimelineWidget({
    super.key,
    required this.symbol,
    this.showUpcomingOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = showUpcomingOnly
        ? ref.watch(upcomingEventsProvider(symbol))
        : ref.watch(eventsProvider(symbol));

    return eventsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Text('Lỗi: $error'),
      ),
      data: (events) {
        if (events.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.event_note, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  Text(
                    showUpcomingOnly
                        ? 'Chưa có sự kiện sắp tới'
                        : 'Chưa có sự kiện nào',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  showUpcomingOnly ? 'Sự kiện sắp tới' : 'Sự kiện',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: events.length,
                itemBuilder: (context, index) {
                  final event = events[index];
                  return _buildEventItem(context, ref, event);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEventItem(BuildContext context, WidgetRef ref, StockEvent event) {
    final isUpcoming = event.isUpcoming && event.eventDate.isAfter(DateTime.now());
    final color = event.getEventTypeColor();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 1,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            event.getEventTypeIcon(),
            color: color,
            size: 20,
          ),
        ),
        title: Text(
          event.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              DateFormat('dd/MM/yyyy').format(event.eventDate),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            if (event.description != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  event.description!,
                  style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                event.getEventTypeDisplayName(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            if (event.value != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${event.value}${event.currency}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
          ],
        ),
        onTap: () => _showEventDetails(context, event),
        onLongPress: () => _showEventMenu(context, ref, event),
      ),
    );
  }

  void _showEventDetails(BuildContext context, StockEvent event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Loại sự kiện:', event.getEventTypeDisplayName()),
            const SizedBox(height: 8),
            _buildDetailRow('Ngày sự kiện:', DateFormat('dd/MM/yyyy').format(event.eventDate)),
            if (event.announcementDate != null)
              ...[
                const SizedBox(height: 8),
                _buildDetailRow('Ngày công bố:', DateFormat('dd/MM/yyyy').format(event.announcementDate!)),
              ],
            if (event.value != null)
              ...[
                const SizedBox(height: 8),
                _buildDetailRow('Giá trị:', '${event.value} ${event.currency}'),
              ],
            if (event.description != null)
              ...[
                const SizedBox(height: 8),
                _buildDetailRow('Mô tả:', event.description!),
              ],
            const SizedBox(height: 8),
            _buildDetailRow('Nguồn:', event.source),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _showEventMenu(BuildContext context, WidgetRef ref, StockEvent event) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Tùy chọn sự kiện',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Chỉnh sửa'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement edit event
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Xóa', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Xác nhận xóa'),
                    content: const Text('Bạn chắc chắn muốn xóa sự kiện này?'),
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
                  await ref.read(deleteEventProvider((symbol, event.id)).future);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }
}
