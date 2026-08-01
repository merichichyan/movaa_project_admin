class OfferModel {
  final String id;
  final String title;
  final String? titleHy;
  final String? titleEn;
  final String? titleRu;
  final String subtitle;
  final String? subtitleHy;
  final String? subtitleEn;
  final String? subtitleRu;
  final String badgeText;
  final String? badgeTextHy;
  final String? badgeTextEn;
  final String? badgeTextRu;
  final double? discountPercent;
  final String? salonId;
  final String? salonName;
  final String? specialistId;
  final String? specialistName;
  final String? imageUrl;
  final String? validUntil;
  final int orderIndex;
  final bool isActive;
  final DateTime createdAt;

  const OfferModel({
    required this.id,
    required this.title,
    this.titleHy,
    this.titleEn,
    this.titleRu,
    required this.subtitle,
    this.subtitleHy,
    this.subtitleEn,
    this.subtitleRu,
    this.badgeText = 'SPECIAL OFFER',
    this.badgeTextHy,
    this.badgeTextEn,
    this.badgeTextRu,
    this.discountPercent,
    this.salonId,
    this.salonName,
    this.specialistId,
    this.specialistName,
    this.imageUrl,
    this.validUntil,
    this.orderIndex = 0,
    this.isActive = true,
    required this.createdAt,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) => (json[k1] ?? json[k2])?.toString();

    return OfferModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      title: (json['title'] ?? json['Title'] ?? '').toString(),
      titleHy: getStr('titleHy', 'TitleHy'),
      titleEn: getStr('titleEn', 'TitleEn'),
      titleRu: getStr('titleRu', 'TitleRu'),
      subtitle: (json['subtitle'] ?? json['Subtitle'] ?? '').toString(),
      subtitleHy: getStr('subtitleHy', 'SubtitleHy'),
      subtitleEn: getStr('subtitleEn', 'SubtitleEn'),
      subtitleRu: getStr('subtitleRu', 'SubtitleRu'),
      badgeText: (json['badgeText'] ?? json['BadgeText'] ?? 'SPECIAL OFFER').toString(),
      badgeTextHy: getStr('badgeTextHy', 'BadgeTextHy'),
      badgeTextEn: getStr('badgeTextEn', 'BadgeTextEn'),
      badgeTextRu: getStr('badgeTextRu', 'BadgeTextRu'),
      discountPercent: double.tryParse((json['discountPercent'] ?? json['DiscountPercent'] ?? '').toString()),
      salonId: getStr('salonId', 'SalonId'),
      salonName: getStr('salonName', 'SalonName'),
      specialistId: getStr('specialistId', 'SpecialistId'),
      specialistName: getStr('specialistName', 'SpecialistName'),
      imageUrl: getStr('imageUrl', 'ImageUrl'),
      validUntil: getStr('validUntil', 'ValidUntil'),
      orderIndex: int.tryParse((json['orderIndex'] ?? json['OrderIndex'] ?? '0').toString()) ?? 0,
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
      createdAt: DateTime.tryParse((json['createdAt'] ?? json['CreatedAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}
