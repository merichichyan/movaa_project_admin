import 'dart:convert';

class SalonModel {
  final String id;
  final String name;
  final String? nameHyVal;
  final String? nameEnVal;
  final String? nameRuVal;
  final String? category;
  final String address;
  final String? addressHyVal;
  final String? addressEnVal;
  final String? addressRuVal;
  final String phone;
  final String additionalPhonesJson;
  final String? email;
  final String? description;
  final String? logoUrl;
  final String? ownerName;
  final String? ownerPhone;
  final String? taxId;
  final double rating;
  final int reviewCount;
  final bool isBlocked;
  final bool isActivated;
  final String? createdAt;
  final String? updatedAt;
  final Map<String, dynamic> rawJson;

  SalonModel({
    required this.id,
    required this.name,
    this.nameHyVal,
    this.nameEnVal,
    this.nameRuVal,
    this.category,
    required this.address,
    this.addressHyVal,
    this.addressEnVal,
    this.addressRuVal,
    required this.phone,
    this.additionalPhonesJson = '[]',
    this.email,
    this.description,
    this.logoUrl,
    this.ownerName,
    this.ownerPhone,
    this.taxId,
    required this.rating,
    required this.reviewCount,
    required this.isBlocked,
    this.isActivated = false,
    this.createdAt,
    this.updatedAt,
    this.rawJson = const {},
  });

  String get nameHy => (nameHyVal != null && nameHyVal!.isNotEmpty) ? nameHyVal! : name;
  String get nameEn => nameEnVal ?? '';
  String get nameRu => nameRuVal ?? '';

  String get addressHy => (addressHyVal != null && addressHyVal!.isNotEmpty) ? addressHyVal! : address;
  String get addressEn => addressEnVal ?? '';
  String get addressRu => addressRuVal ?? '';

  List<String> get additionalPhones {
    try {
      if (additionalPhonesJson.isEmpty || additionalPhonesJson == '[]') return [];
      final List parsed = jsonDecode(additionalPhonesJson);
      return parsed.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  factory SalonModel.fromJson(Map<String, dynamic> json) {
    String? getStr(String k1, String k2) {
      final v = (json[k1] ?? json[k2])?.toString();
      return (v != null && v.trim().isNotEmpty && v.trim().toLowerCase() != 'null') ? v.trim() : null;
    }

    return SalonModel(
      id: json['id']?.toString() ?? json['Id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['Name']?.toString() ?? '',
      nameHyVal: getStr('nameHy', 'NameHy'),
      nameEnVal: getStr('nameEn', 'NameEn'),
      nameRuVal: getStr('nameRu', 'NameRu'),
      category: getStr('category', 'Category'),
      address: json['address']?.toString() ?? json['Address']?.toString() ?? '',
      addressHyVal: getStr('addressHy', 'AddressHy'),
      addressEnVal: getStr('addressEn', 'AddressEn'),
      addressRuVal: getStr('addressRu', 'AddressRu'),
      phone: json['phone']?.toString() ?? json['Phone']?.toString() ?? json['phoneNumber']?.toString() ?? '',
      additionalPhonesJson: json['additionalPhonesJson']?.toString() ?? json['AdditionalPhonesJson']?.toString() ?? '[]',
      email: getStr('email', 'Email'),
      description: getStr('description', 'Description'),
      logoUrl: getStr('logoUrl', 'LogoUrl'),
      ownerName: getStr('ownerName', 'OwnerName') ?? getStr('ownerFullName', 'OwnerFullName'),
      ownerPhone: getStr('ownerPhone', 'OwnerPhone') ?? getStr('ownerPhoneNumber', 'OwnerPhoneNumber'),
      taxId: getStr('taxId', 'TaxId'),
      rating: (json['rating'] ?? json['Rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['reviewCount'] ?? json['ReviewCount'] as num?)?.toInt() ?? 0,
      isBlocked: json['isBlocked'] == true || json['IsBlocked'] == true,
      isActivated: json['isActivated'] == true || json['IsActivated'] == true,
      createdAt: getStr('createdAt', 'CreatedAt'),
      updatedAt: getStr('updatedAt', 'UpdatedAt'),
      rawJson: json,
    );
  }
}
