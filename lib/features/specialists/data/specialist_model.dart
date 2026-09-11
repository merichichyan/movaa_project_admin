import 'dart:convert';
import 'social_link_model.dart';

class SpecialistModel {
  final String id;
  final String name;
  final String? nameHyVal;
  final String? nameEnVal;
  final String? nameRuVal;
  final String? jobTitle;
  final String? jobTitleHyVal;
  final String? jobTitleEnVal;
  final String? jobTitleRuVal;
  final String category;
  final String phone;
  final String? email;
  final String? salonId;
  final String? salonName;
  final double rating;
  final int reviewCount;
  final String? avatarUrl;
  final String? bio;
  final String? bioHyVal;
  final String? bioEnVal;
  final String? bioRuVal;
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
  final Map<String, dynamic> rawJson;

  SpecialistModel({
    required this.id,
    required this.name,
    this.nameHyVal,
    this.nameEnVal,
    this.nameRuVal,
    this.jobTitle,
    this.jobTitleHyVal,
    this.jobTitleEnVal,
    this.jobTitleRuVal,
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
    this.bioHyVal,
    this.bioEnVal,
    this.bioRuVal,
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
    this.rawJson = const {},
  });

  String get nameHy => (nameHyVal != null && nameHyVal!.isNotEmpty) ? nameHyVal! : name;
  String get nameEn => nameEnVal ?? '';
  String get nameRu => nameRuVal ?? '';

  String get jobTitleHy => (jobTitleHyVal != null && jobTitleHyVal!.isNotEmpty) ? jobTitleHyVal! : (jobTitle ?? '');
  String get jobTitleEn => jobTitleEnVal ?? '';
  String get jobTitleRu => jobTitleRuVal ?? '';

  String get bioHy => (bioHyVal != null && bioHyVal!.isNotEmpty) ? bioHyVal! : (bio ?? '');
  String get bioEn => bioEnVal ?? '';
  String get bioRu => bioRuVal ?? '';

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

    String? getStr(String k1, String k2) {
      final v = (json[k1] ?? json[k2])?.toString();
      return (v != null && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') ? v.trim() : null;
    }

    return SpecialistModel(
      id: json['id']?.toString() ?? json['Id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['Name']?.toString() ?? '',
      nameHyVal: getStr('nameHy', 'NameHy'),
      nameEnVal: getStr('nameEn', 'NameEn'),
      nameRuVal: getStr('nameRu', 'NameRu'),
      jobTitle: getStr('jobTitle', 'JobTitle'),
      jobTitleHyVal: getStr('jobTitleHy', 'JobTitleHy'),
      jobTitleEnVal: getStr('jobTitleEn', 'JobTitleEn'),
      jobTitleRuVal: getStr('jobTitleRu', 'JobTitleRu'),
      category: json['category']?.toString() ?? json['Category']?.toString() ?? '',
      phone: json['phone']?.toString() ?? json['Phone']?.toString() ?? '',
      additionalPhonesJson: json['additionalPhonesJson']?.toString() ?? json['AdditionalPhonesJson']?.toString() ?? '[]',
      email: getStr('email', 'Email'),
      salonId: getStr('salonId', 'SalonId'),
      salonName: getStr('salonName', 'SalonName'),
      rating: (json['rating'] ?? json['Rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['reviewCount'] ?? json['ReviewCount'] as num?)?.toInt() ?? 0,
      avatarUrl: getStr('avatarUrl', 'AvatarUrl'),
      bio: getStr('bio', 'Bio'),
      bioHyVal: getStr('bioHy', 'BioHy'),
      bioEnVal: getStr('bioEn', 'BioEn'),
      bioRuVal: getStr('bioRu', 'BioRu'),
      experienceYears: (json['experienceYears'] ?? json['ExperienceYears'] as num?)?.toInt() ?? 0,
      workingHours: getStr('workingHours', 'WorkingHours'),
      commissionRate: (json['commissionRate'] ?? json['CommissionRate'] as num?)?.toDouble() ?? 0.0,
      servicesJson: json['servicesJson']?.toString() ?? json['ServicesJson']?.toString() ?? '[]',
      workplacesJson: json['workplacesJson']?.toString() ?? json['WorkplacesJson']?.toString() ?? '[]',
      socialLinks: parsedSocialLinks,
      isBlocked: json['isBlocked'] == true || json['IsBlocked'] == true,
      isActivated: json['isActivated'] == true || json['IsActivated'] == true,
      createdAt: getStr('createdAt', 'CreatedAt'),
      updatedAt: getStr('updatedAt', 'UpdatedAt'),
      rawJson: json,
    );
  }
}
