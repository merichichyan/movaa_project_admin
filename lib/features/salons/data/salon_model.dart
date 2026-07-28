class SalonModel {
  final String id;
  final String name;
  final String? category;
  final String address;
  final String phone;
  final String? email;
  final String? description;
  final String? logoUrl;
  final String? ownerName;
  final String? ownerPhone;
  final String? taxId;
  final double rating;
  final int reviewCount;
  final bool isBlocked;
  final String? createdAt;
  final String? updatedAt;

  SalonModel({
    required this.id,
    required this.name,
    this.category,
    required this.address,
    required this.phone,
    this.email,
    this.description,
    this.logoUrl,
    this.ownerName,
    this.ownerPhone,
    this.taxId,
    required this.rating,
    required this.reviewCount,
    required this.isBlocked,
    this.createdAt,
    this.updatedAt,
  });

  factory SalonModel.fromJson(Map<String, dynamic> json) {
    return SalonModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString(),
      address: json['address']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      ownerName: json['ownerName']?.toString(),
      ownerPhone: json['ownerPhone']?.toString(),
      taxId: json['taxId']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      isBlocked: json['isBlocked'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
