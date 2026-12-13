class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String role;

  /// Đường dẫn ảnh đại diện. Ảnh tải lên máy chủ là đường dẫn tương đối
  /// ("/uploads/avatars/..."), ảnh Google là link đầy đủ -> dùng
  /// ApiConstants.mediaUrl() để ra địa chỉ hiển thị được.
  final String? avatarUrl;

  /// false = tài khoản đăng nhập bằng Google, không có mật khẩu để đổi.
  final bool hasPassword;

  /// SĐT liên hệ (13/12/2026). Lưu tự động sau lần đặt lịch đầu tiên.
  final String? phone;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.avatarUrl,
    this.hasPassword = true,
    this.phone,
  });

  /// Cập nhật SĐT tại chỗ (sau khi đặt lịch, backend đã lưu số này vào hồ sơ)
  UserModel copyWithPhone(String? phone) => UserModel(
        id: id,
        fullName: fullName,
        email: email,
        role: role,
        avatarUrl: avatarUrl,
        hasPassword: hasPassword,
        phone: phone,
      );

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      avatarUrl: json['avatar_url'] as String?,
      hasPassword: json['has_password'] as bool? ?? true,
      phone: json['phone'] as String?,
    );
  }
}
