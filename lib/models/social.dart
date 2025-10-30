import 'package:json_annotation/json_annotation.dart';

part 'social.g.dart';

@JsonSerializable()
class Comment {
  final String id;
  final String symbol;
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final int likes;
  final List<String> likedBy;
  final List<Reply> replies;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Comment({
    required this.id,
    required this.symbol,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    required this.likes,
    required this.likedBy,
    required this.replies,
    required this.createdAt,
    this.updatedAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) =>
      _$CommentFromJson(json);

  Map<String, dynamic> toJson() => _$CommentToJson(this);

  Comment copyWith({
    String? id,
    String? symbol,
    String? userId,
    String? userName,
    String? userAvatar,
    String? content,
    int? likes,
    List<String>? likedBy,
    List<Reply>? replies,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Comment(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      content: content ?? this.content,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
      replies: replies ?? this.replies,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Like comment
  Comment like(String likerUserId) {
    if (likedBy.contains(likerUserId)) {
      return this; // Already liked
    }
    return copyWith(
      likes: likes + 1,
      likedBy: [...likedBy, likerUserId],
    );
  }

  // Unlike comment
  Comment unlike(String likerUserId) {
    if (!likedBy.contains(likerUserId)) {
      return this; // Not liked
    }
    return copyWith(
      likes: likes - 1,
      likedBy: likedBy.where((id) => id != likerUserId).toList(),
    );
  }

  // Add reply
  Comment addReply(Reply reply) {
    return copyWith(replies: [...replies, reply]);
  }

  // Remove reply
  Comment removeReply(String replyId) {
    return copyWith(
      replies: replies.where((r) => r.id != replyId).toList(),
    );
  }
}

@JsonSerializable()
class Reply {
  final String id;
  final String commentId;
  final String userId;
  final String userName;
  final String userAvatar;
  final String content;
  final int likes;
  final List<String> likedBy;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Reply({
    required this.id,
    required this.commentId,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.content,
    required this.likes,
    required this.likedBy,
    required this.createdAt,
    this.updatedAt,
  });

  factory Reply.fromJson(Map<String, dynamic> json) => _$ReplyFromJson(json);

  Map<String, dynamic> toJson() => _$ReplyToJson(this);

  Reply copyWith({
    String? id,
    String? commentId,
    String? userId,
    String? userName,
    String? userAvatar,
    String? content,
    int? likes,
    List<String>? likedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reply(
      id: id ?? this.id,
      commentId: commentId ?? this.commentId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      content: content ?? this.content,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Reply like(String likerUserId) {
    if (likedBy.contains(likerUserId)) {
      return this;
    }
    return copyWith(
      likes: likes + 1,
      likedBy: [...likedBy, likerUserId],
    );
  }

  Reply unlike(String likerUserId) {
    if (!likedBy.contains(likerUserId)) {
      return this;
    }
    return copyWith(
      likes: likes - 1,
      likedBy: likedBy.where((id) => id != likerUserId).toList(),
    );
  }
}

@JsonSerializable()
class PortfolioShare {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String title;
  final String? description;
  final List<PortfolioItem> items;
  final double totalValue;
  final double totalProfit;
  final double profitPercent;
  final int views;
  final int likes;
  final List<String> likedBy;
  final bool isPublic;
  final DateTime createdAt;
  final DateTime? updatedAt;

  PortfolioShare({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.title,
    this.description,
    required this.items,
    required this.totalValue,
    required this.totalProfit,
    required this.profitPercent,
    required this.views,
    required this.likes,
    required this.likedBy,
    required this.isPublic,
    required this.createdAt,
    this.updatedAt,
  });

  factory PortfolioShare.fromJson(Map<String, dynamic> json) =>
      _$PortfolioShareFromJson(json);

  Map<String, dynamic> toJson() => _$PortfolioShareToJson(this);

  PortfolioShare copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatar,
    String? title,
    String? description,
    List<PortfolioItem>? items,
    double? totalValue,
    double? totalProfit,
    double? profitPercent,
    int? views,
    int? likes,
    List<String>? likedBy,
    bool? isPublic,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PortfolioShare(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      title: title ?? this.title,
      description: description ?? this.description,
      items: items ?? this.items,
      totalValue: totalValue ?? this.totalValue,
      totalProfit: totalProfit ?? this.totalProfit,
      profitPercent: profitPercent ?? this.profitPercent,
      views: views ?? this.views,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
      isPublic: isPublic ?? this.isPublic,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // View share
  PortfolioShare view() {
    return copyWith(views: views + 1);
  }

  // Like share
  PortfolioShare like(String likerUserId) {
    if (likedBy.contains(likerUserId)) {
      return this;
    }
    return copyWith(
      likes: likes + 1,
      likedBy: [...likedBy, likerUserId],
    );
  }

  // Unlike share
  PortfolioShare unlike(String likerUserId) {
    if (!likedBy.contains(likerUserId)) {
      return this;
    }
    return copyWith(
      likes: likes - 1,
      likedBy: likedBy.where((id) => id != likerUserId).toList(),
    );
  }
}

@JsonSerializable()
class PortfolioItem {
  final String symbol;
  final String name;
  final double quantity;
  final double buyPrice;
  final double currentPrice;

  PortfolioItem({
    required this.symbol,
    required this.name,
    required this.quantity,
    required this.buyPrice,
    required this.currentPrice,
  });

  factory PortfolioItem.fromJson(Map<String, dynamic> json) =>
      _$PortfolioItemFromJson(json);

  Map<String, dynamic> toJson() => _$PortfolioItemToJson(this);
}

@JsonSerializable()
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? avatar;
  final String? bio;
  final int followers;
  final int following;
  final List<String> followedBy;
  final bool isFollowing;
  final int totalShares;
  final int totalComments;
  final DateTime createdAt;
  final DateTime? updatedAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    this.bio,
    required this.followers,
    required this.following,
    required this.followedBy,
    required this.isFollowing,
    required this.totalShares,
    required this.totalComments,
    required this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? avatar,
    String? bio,
    int? followers,
    int? following,
    List<String>? followedBy,
    bool? isFollowing,
    int? totalShares,
    int? totalComments,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatar: avatar ?? this.avatar,
      bio: bio ?? this.bio,
      followers: followers ?? this.followers,
      following: following ?? this.following,
      followedBy: followedBy ?? this.followedBy,
      isFollowing: isFollowing ?? this.isFollowing,
      totalShares: totalShares ?? this.totalShares,
      totalComments: totalComments ?? this.totalComments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Follow user
  UserProfile follow() {
    if (followedBy.contains(id)) {
      return this;
    }
    return copyWith(
      followers: followers + 1,
      followedBy: [...followedBy, id],
      isFollowing: true,
    );
  }

  // Unfollow user
  UserProfile unfollow() {
    if (!followedBy.contains(id)) {
      return this;
    }
    return copyWith(
      followers: followers - 1,
      followedBy: followedBy.where((uid) => uid != id).toList(),
      isFollowing: false,
    );
  }
}
