import 'dart:convert';
import 'social_link_model.dart';

class SpecialistModel {
  final String id;
  final String name;
  final String? jobTitle;
  final String category;
  final String phone;
  final String? email;
  final String? salonId;
  final String? salonName;
  final double rating;
  final int reviewCount;
  final String? avatarUrl;
  final String? bio;
  final int experienceYears;
  final String? workingHours;
  final double commissionRate;
  final String servicesJson;
  final String workplacesJson;
  final String additionalPhonesJson;
  final List<SocialLinkModel> socialLinks;
  final bool isBlocked;
  final bool isActivated;
  final String? createdAt;
  final String? updatedAt;

  SpecialistModel({
    required this.id,
    required this.name,
    this.jobTitle,
    required this.category,
    required this.phone,
    this.additionalPhonesJson = '[]',
    this.email,
    this.salonId,
    this.salonName,
    required this.rating,
    required this.reviewCount,
    this.avatarUrl,
    this.bio,
    this.experienceYears = 0,
    this.workingHours,
    this.commissionRate = 0.0,
    this.servicesJson = '[]',
    this.workplacesJson = '[]',
    this.socialLinks = const [],
    required this.isBlocked,
    this.isActivated = false,
    this.createdAt,
    this.updatedAt,
  });

  String get nameHy => name;
  String get nameEn => '';
  String get nameRu => '';

  String get jobTitleHy => jobTitle ?? '';
  String get jobTitleEn => '';
  String get jobTitleRu => '';

  String get bioHy => bio ?? '';
  String get bioEn => '';
  String get bioRu => '';

  List<String> get additionalPhones {
    try {
      if (additionalPhonesJson.isEmpty || additionalPhonesJson == '[]') return [];
      final List parsed = jsonDecode(additionalPhonesJson);
      return parsed.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  List<String> get allPhones {
    final list = <String>[if (phone.isNotEmpty) phone];
    for (final p in additionalPhones) {
      if (p.isNotEmpty && !list.contains(p)) {
        list.add(p);
      }
    }
    return list;
  }

  factory SpecialistModel.fromJson(Map<String, dynamic> json) {
    List<SocialLinkModel> parsedSocialLinks = [];
    try {
      final rawList = json['socialLinks'] ?? json['SocialLinks'];
      if (rawList is List) {
        parsedSocialLinks = rawList.map((e) => SocialLinkModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (_) {}

    return SpecialistModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      jobTitle: json['jobTitle']?.toString(),
      category: json['category']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      additionalPhonesJson: json['additionalPhonesJson']?.toString() ?? json['AdditionalPhonesJson']?.toString() ?? '[]',
      email: json['email']?.toString(),
      salonId: json['salonId']?.toString(),
      salonName: json['salonName']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      avatarUrl: json['avatarUrl']?.toString(),
      bio: json['bio']?.toString(),
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 0,
      workingHours: json['workingHours']?.toString(),
      commissionRate: (json['commissionRate'] as num?)?.toDouble() ?? 0.0,
      servicesJson: json['servicesJson']?.toString() ?? json['ServicesJson']?.toString() ?? '[]',
      workplacesJson: json['workplacesJson']?.toString() ?? json['WorkplacesJson']?.toString() ?? '[]',
      socialLinks: parsedSocialLinks,
      isBlocked: json['isBlocked'] == true,
      isActivated: json['isActivated'] == true,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
