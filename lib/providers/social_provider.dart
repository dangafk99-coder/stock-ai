import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/social.dart';
import '../services/social_service.dart';
import 'auth_provider.dart';

// ============ COMMENTS ============

// Get comments for symbol
final commentsProvider = FutureProvider.family<List<Comment>, String>((ref, symbol) async {
  return SocialService.getCommentsForSymbol(symbol);
});

// Add comment
final addCommentProvider =
    FutureProvider.family<bool, (String, Comment)>((ref, params) async {
  final result = await SocialService.addComment(params.$1, params.$2);
  if (result) {
    ref.invalidate(commentsProvider(params.$1));
  }
  return result;
});

// Delete comment
final deleteCommentProvider =
    FutureProvider.family<bool, (String, String)>((ref, params) async {
  final result = await SocialService.deleteComment(params.$1, params.$2);
  if (result) {
    ref.invalidate(commentsProvider(params.$1));
  }
  return result;
});

// Like comment
final likeCommentProvider =
    FutureProvider.family<bool, (String, String)>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.likeComment(
    params.$1,
    params.$2,
    authState.user!.id,
  );
  if (result) {
    ref.invalidate(commentsProvider(params.$1));
  }
  return result;
});

// Unlike comment
final unlikeCommentProvider =
    FutureProvider.family<bool, (String, String)>((ref, params) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.unlikeComment(
    params.$1,
    params.$2,
    authState.user!.id,
  );
  if (result) {
    ref.invalidate(commentsProvider(params.$1));
  }
  return result;
});

// Add reply
final addReplyProvider =
    FutureProvider.family<bool, (String, String, Reply)>((ref, params) async {
  final result = await SocialService.addReply(params.$1, params.$2, params.$3);
  if (result) {
    ref.invalidate(commentsProvider(params.$1));
  }
  return result;
});

// ============ PORTFOLIO SHARES ============

// Get all shared portfolios
final sharedPortfoliosProvider = FutureProvider<List<PortfolioShare>>((ref) async {
  return SocialService.getSharedPortfolios();
});

// Get shares by user
final userSharesProvider =
    FutureProvider.family<List<PortfolioShare>, String>((ref, userId) async {
  return SocialService.getSharesByUser(userId);
});

// Share portfolio
final sharePortfolioProvider =
    FutureProvider.family<bool, PortfolioShare>((ref, share) async {
  final result = await SocialService.sharePortfolio(share);
  if (result) {
    ref.invalidate(sharedPortfoliosProvider);
    ref.invalidate(userSharesProvider(share.userId));
  }
  return result;
});

// Delete share
final deleteShareProvider = FutureProvider.family<bool, String>((ref, shareId) async {
  final result = await SocialService.deleteShare(shareId);
  if (result) {
    ref.invalidate(sharedPortfoliosProvider);
  }
  return result;
});

// Like share
final likeShareProvider =
    FutureProvider.family<bool, String>((ref, shareId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.likeShare(shareId, authState.user!.id);
  if (result) {
    ref.invalidate(sharedPortfoliosProvider);
  }
  return result;
});

// Unlike share
final unlikeShareProvider =
    FutureProvider.family<bool, String>((ref, shareId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.unlikeShare(shareId, authState.user!.id);
  if (result) {
    ref.invalidate(sharedPortfoliosProvider);
  }
  return result;
});

// View share
final viewShareProvider = FutureProvider.family<bool, String>((ref, shareId) async {
  return SocialService.viewShare(shareId);
});

// ============ USER PROFILES ============

// Get user profile
final userProfileProvider =
    FutureProvider.family<UserProfile?, String>((ref, userId) async {
  return SocialService.getUserProfile(userId);
});

// Follow user
final followUserProvider =
    FutureProvider.family<bool, String>((ref, targetUserId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.followUser(authState.user!.id, targetUserId);
  if (result) {
    ref.invalidate(userProfileProvider(targetUserId));
  }
  return result;
});

// Unfollow user
final unfollowUserProvider =
    FutureProvider.family<bool, String>((ref, targetUserId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) return false;

  final result = await SocialService.unfollowUser(authState.user!.id, targetUserId);
  if (result) {
    ref.invalidate(userProfileProvider(targetUserId));
  }
  return result;
});
