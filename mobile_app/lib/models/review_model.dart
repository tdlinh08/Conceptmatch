import '../core/constants/api_constants.dart';

class ReviewModel {
  final String id;
  final int stars;
  final String? comment;
  final DateTime createdAt;
  final String userName;
  final String? userAvatar;

  /// Phản hồi của chủ studio (13/12/2026), null = chưa trả lời
  final String? ownerReply;
  final DateTime? ownerRepliedAt;

  ReviewModel({
    required this.id,
    required this.stars,
    this.comment,
    required this.createdAt,
    required this.userName,
    this.userAvatar,
    this.ownerReply,
    this.ownerRepliedAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return ReviewModel(
      id: json['id'] as String,
      stars: json['stars'] as int,
      comment: json['comment'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      userName: user['full_name'] as String,
      // Ảnh đại diện upload lên máy chủ là đường dẫn tương đối -> ghép thành link đầy đủ
      userAvatar: ApiConstants.mediaUrl(user['avatar_url'] as String?),
      ownerReply: json['owner_reply'] as String?,
      ownerRepliedAt: json['owner_replied_at'] is String
          ? DateTime.parse(json['owner_replied_at'] as String).toLocal()
          : null,
    );
  }
}
