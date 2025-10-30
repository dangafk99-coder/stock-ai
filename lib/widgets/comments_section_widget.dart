import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/social.dart';
import '../providers/social_provider.dart';
import '../providers/auth_provider.dart';

class CommentsSectionWidget extends ConsumerStatefulWidget {
  final String symbol;

  const CommentsSectionWidget({
    super.key,
    required this.symbol,
  });

  @override
  ConsumerState<CommentsSectionWidget> createState() =>
      _CommentsSectionWidgetState();
}

class _CommentsSectionWidgetState extends ConsumerState<CommentsSectionWidget> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentsProvider(widget.symbol));
    final authState = ref.watch(authProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.chat, color: Colors.blue),
              const SizedBox(width: 8),
              const Text(
                'Bình luận',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              commentsAsync.maybeWhen(
                data: (comments) => Text(
                  '${comments.length}',
                  style: const TextStyle(color: Colors.grey),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Add comment form
        if (authState.user != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: Text(
                    authState.user!.email[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Chia sẻ ý kiến của bạn...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _submitComment,
                  icon: const Icon(Icons.send, color: Colors.blue),
                ),
              ],
            ),
          ),

        // Comments list
        Expanded(
          child: commentsAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Lỗi: $error')),
            data: (comments) {
              if (comments.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_outlined,
                          size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text(
                        'Chưa có bình luận',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final comment = comments[index];
                  return _buildCommentItem(context, comment);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCommentItem(BuildContext context, Comment comment) {
    final authState = ref.watch(authProvider);
    final isLiked = authState.user != null &&
        comment.likedBy.contains(authState.user!.id);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author info
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: comment.userAvatar.isNotEmpty
                      ? NetworkImage(comment.userAvatar)
                      : null,
                  child: comment.userAvatar.isEmpty
                      ? Text(comment.userName[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('dd/MM/yyyy HH:mm')
                            .format(comment.createdAt),
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Comment content
            Text(comment.content),
            const SizedBox(height: 8),

            // Actions
            Row(
              children: [
                // Like button
                if (authState.user != null)
                  TextButton.icon(
                    onPressed: () async {
                      if (isLiked) {
                        await ref.read(
                          unlikeCommentProvider((widget.symbol, comment.id)).future,
                        );
                      } else {
                        await ref.read(
                          likeCommentProvider((widget.symbol, comment.id)).future,
                        );
                      }
                    },
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? Colors.red : Colors.grey,
                      size: 18,
                    ),
                    label: Text(
                      '${comment.likes}',
                      style: TextStyle(
                        color: isLiked ? Colors.red : Colors.grey,
                      ),
                    ),
                  ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.reply, size: 18, color: Colors.grey),
                  label: const Text('Trả lời'),
                ),
              ],
            ),

            // Replies
            if (comment.replies.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  children: List.generate(
                    comment.replies.length,
                    (index) => _buildReplyItem(comment.replies[index]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyItem(Reply reply) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 40),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage: reply.userAvatar.isNotEmpty
                ? NetworkImage(reply.userAvatar)
                : null,
            child: reply.userAvatar.isEmpty
                ? Text(
                    reply.userName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 12),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reply.userName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  Text(reply.content, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _submitComment() async {
    final authState = ref.read(authProvider);
    if (authState.user == null || _commentController.text.isEmpty) {
      return;
    }

    final comment = Comment(
      id: 'comment_${DateTime.now().millisecondsSinceEpoch}',
      symbol: widget.symbol,
      userId: authState.user!.id,
      userName: authState.user!.email.split('@')[0],
      userAvatar: '',
      content: _commentController.text,
      likes: 0,
      likedBy: [],
      replies: [],
      createdAt: DateTime.now(),
    );

    await ref.read(addCommentProvider((widget.symbol, comment)).future);
    _commentController.clear();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bình luận đã được thêm'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
