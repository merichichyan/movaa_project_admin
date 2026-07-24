class UserModel {
  final String id;
  final String phone;
  final String fullName;
  final String email;
  final String role;
  final String status;
  final bool isBlocked;
  final bool isOnboardingCompleted;
  final String? createdAt;
  final String? updatedAt;

  UserModel({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.isBlocked,
    required this.isOnboardingCompleted,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      status: json['status']?.toString() ?? 'Active',
      isBlocked: json['isBlocked'] == true,
      isOnboardingCompleted: json['isOnboardingCompleted'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
