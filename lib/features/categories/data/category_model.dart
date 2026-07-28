class CategoryModel {
  final String id;
  final String nameHy;
  final String nameEn;
  final String nameRu;
  final String iconName;
  final int displayOrder;
  final bool isActive;
  final String? createdAt;

  CategoryModel({
    required this.id,
    required this.nameHy,
    required this.nameEn,
    required this.nameRu,
    this.iconName = 'grid_view_rounded',
    this.displayOrder = 0,
    this.isActive = true,
    this.createdAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      nameHy: json['nameHy']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['nameHy']?.toString() ?? '',
      nameRu: json['nameRu']?.toString() ?? json['nameHy']?.toString() ?? '',
      iconName: json['iconName']?.toString() ?? 'grid_view_rounded',
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] != false,
      createdAt: json['createdAt']?.toString(),
    );
  }
}
