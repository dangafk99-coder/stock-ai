import 'package:flutter/foundation.dart';
import '../models/social.dart';
import 'cache_service.dart';

class SocialService {
  static const String _kCommentsKey = 'comments';
  static const String _kSharesKey = 'portfolio_shares';
  static const String _kProfilesKey = 'user_profiles';

  // ============ COMMENTS ============

  /// Get all comments for a symbol
  static Future<List<Comment>> getCommentsForSymbol(String symbol) async {
    try {
      final data = await CacheService.get('${_kCommentsKey}_$symbol');
      if (data == null) return [];

      if (data is List) {
        return data
            .map((item) => Comment.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading comments: $e');
      return [];
    }
  }

  /// Add comment
  static Future<bool> addComment(String symbol, Comment comment) async {
    try {
      final comments = await getCommentsForSymbol(symbol);
      comments.insert(0, comment); // Add to top
      await _saveComments(symbol, comments);
      return true;
    } catch (e) {
      debugPrint('Error adding comment: $e');
      return false;
    }
  }

  /// Delete comment
  static Future<bool> deleteComment(String symbol, String commentId) async {
    try {
      final comments = await getCommentsForSymbol(symbol);
      comments.removeWhere((c) => c.id == commentId);
      await _saveComments(symbol, comments);
      return true;
    } catch (e) {
      debugPrint('Error deleting comment: $e');
      return false;
    }
  }

  /// Like comment
  static Future<bool> likeComment(
    String symbol,
    String commentId,
    String userId,
  ) async {
    try {
      final comments = await getCommentsForSymbol(symbol);
      final index = comments.indexWhere((c) => c.id == commentId);

      if (index >= 0) {
        comments[index] = comments[index].like(userId);
        await _saveComments(symbol, comments);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error liking comment: $e');
      return false;
    }
  }

  /// Unlike comment
  static Future<bool> unlikeComment(
    String symbol,
    String commentId,
    String userId,
  ) async {
    try {
      final comments = await getCommentsForSymbol(symbol);
      final index = comments.indexWhere((c) => c.id == commentId);

      if (index >= 0) {
        comments[index] = comments[index].unlike(userId);
        await _saveComments(symbol, comments);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error unliking comment: $e');
      return false;
    }
  }

  /// Add reply to comment
  static Future<bool> addReply(
    String symbol,
    String commentId,
    Reply reply,
  ) async {
    try {
      final comments = await getCommentsForSymbol(symbol);
      final index = comments.indexWhere((c) => c.id == commentId);

      if (index >= 0) {
        comments[index] = comments[index].addReply(reply);
        await _saveComments(symbol, comments);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error adding reply: $e');
      return false;
    }
  }

  // ============ PORTFOLIO SHARES ============

  /// Get all shared portfolios
  static Future<List<PortfolioShare>> getSharedPortfolios() async {
    try {
      final data = await CacheService.get(_kSharesKey);
      if (data == null) return [];

      if (data is List) {
        return data
            .map((item) => PortfolioShare.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading shared portfolios: $e');
      return [];
    }
  }

  /// Get shares by user
  static Future<List<PortfolioShare>> getSharesByUser(String userId) async {
    final all = await getSharedPortfolios();
    return all.where((s) => s.userId == userId).toList();
  }

  /// Share portfolio
  static Future<bool> sharePortfolio(PortfolioShare share) async {
    try {
      final shares = await getSharedPortfolios();
      shares.insert(0, share);
      await _saveShares(shares);
      return true;
    } catch (e) {
      debugPrint('Error sharing portfolio: $e');
      return false;
    }
  }

  /// Delete shared portfolio
  static Future<bool> deleteShare(String shareId) async {
    try {
      final shares = await getSharedPortfolios();
      shares.removeWhere((s) => s.id == shareId);
      await _saveShares(shares);
      return true;
    } catch (e) {
      debugPrint('Error deleting share: $e');
      return false;
    }
  }

  /// Like shared portfolio
  static Future<bool> likeShare(String shareId, String userId) async {
    try {
      final shares = await getSharedPortfolios();
      final index = shares.indexWhere((s) => s.id == shareId);

      if (index >= 0) {
        shares[index] = shares[index].like(userId);
        await _saveShares(shares);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error liking share: $e');
      return false;
    }
  }

  /// Unlike shared portfolio
  static Future<bool> unlikeShare(String shareId, String userId) async {
    try {
      final shares = await getSharedPortfolios();
      final index = shares.indexWhere((s) => s.id == shareId);

      if (index >= 0) {
        shares[index] = shares[index].unlike(userId);
        await _saveShares(shares);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error unliking share: $e');
      return false;
    }
  }

  /// View shared portfolio
  static Future<bool> viewShare(String shareId) async {
    try {
      final shares = await getSharedPortfolios();
      final index = shares.indexWhere((s) => s.id == shareId);

      if (index >= 0) {
        shares[index] = shares[index].view();
        await _saveShares(shares);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error viewing share: $e');
      return false;
    }
  }

  // ============ USER PROFILES ============

  /// Get user profile
  static Future<UserProfile?> getUserProfile(String userId) async {
    try {
      final data = await CacheService.get('${_kProfilesKey}_$userId');
      if (data == null) return null;

      return UserProfile.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      return null;
    }
  }

  /// Save user profile
  static Future<bool> saveUserProfile(UserProfile profile) async {
    try {
      await CacheService.save('${_kProfilesKey}_${profile.id}', profile.toJson());
      return true;
    } catch (e) {
      debugPrint('Error saving user profile: $e');
      return false;
    }
  }

  /// Follow user
  static Future<bool> followUser(String userId, String targetUserId) async {
    try {
      final profile = await getUserProfile(targetUserId);
      if (profile == null) return false;

      final updated = profile.copyWith(
        followers: profile.followers + 1,
        followedBy: [...profile.followedBy, userId],
        isFollowing: true,
      );

      await saveUserProfile(updated);
      return true;
    } catch (e) {
      debugPrint('Error following user: $e');
      return false;
    }
  }

  /// Unfollow user
  static Future<bool> unfollowUser(String userId, String targetUserId) async {
    try {
      final profile = await getUserProfile(targetUserId);
      if (profile == null) return false;

      final updated = profile.copyWith(
        followers: profile.followers - 1,
        followedBy: profile.followedBy.where((id) => id != userId).toList(),
        isFollowing: false,
      );

      await saveUserProfile(updated);
      return true;
    } catch (e) {
      debugPrint('Error unfollowing user: $e');
      return false;
    }
  }

  // ============ PRIVATE HELPERS ============

  static Future<void> _saveComments(
    String symbol,
    List<Comment> comments,
  ) async {
    try {
      final jsonData = comments.map((c) => c.toJson()).toList();
      await CacheService.save('${_kCommentsKey}_$symbol', jsonData);
    } catch (e) {
      debugPrint('Error saving comments: $e');
    }
  }

  static Future<void> _saveShares(List<PortfolioShare> shares) async {
    try {
      final jsonData = shares.map((s) => s.toJson()).toList();
      await CacheService.save(_kSharesKey, jsonData);
    } catch (e) {
      debugPrint('Error saving shares: $e');
    }
  }
}
