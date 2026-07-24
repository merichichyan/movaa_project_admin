class SpecialistModel {
  final String id;
  final String name;
  final String category;
  final String phone;
  final String? email;
  final String? salonId;
  final String? salonName;
  final double rating;
  final int reviewCount;
  final String? avatarUrl;
  final bool isBlocked;
  final String? createdAt;
  final String? updatedAt;

  SpecialistModel({
    required this.id,
    required this.name,
    required this.category,
    required this.phone,
    this.email,
    this.salonId,
    this.salonName,
    required this.rating,
    required this.reviewCount,
    this.avatarUrl,
    required this.isBlocked,
    this.createdAt,
    this.updatedAt,
  });

  factory SpecialistModel.fromJson(Map<String, dynamic> json) {
    return SpecialistModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      salonId: json['salonId']?.toString(),
      salonName: json['salonName']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      avatarUrl: json['avatarUrl']?.toString(),
      isBlocked: json['isBlocked'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
