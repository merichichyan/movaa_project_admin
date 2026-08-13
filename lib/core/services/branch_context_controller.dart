import 'package:flutter/material.dart';

class BranchModel {
  final String id;
  final String organizationId;
  final String name;
  final String address;
  final String phone;
  final String status;

  BranchModel({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.address,
    required this.phone,
    required this.status,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: json['id']?.toString() ?? json['Id']?.toString() ?? '',
      organizationId: json['organizationId']?.toString() ?? json['OrganizationId']?.toString() ?? '',
      name: json['name']?.toString() ?? json['Name']?.toString() ?? 'Branch',
      address: json['address']?.toString() ?? json['Address']?.toString() ?? '',
      phone: json['phone']?.toString() ?? json['Phone']?.toString() ?? '',
      status: json['status']?.toString() ?? json['Status']?.toString() ?? 'ACTIVE',
    );
  }
}

class BranchContextController extends ChangeNotifier {
  static final BranchContextController instance = BranchContextController._internal();
  BranchContextController._internal();

  String? _selectedBranchId; // null means ALL_BRANCHES
  List<BranchModel> _branches = [];
  String? _organizationId;

  String? get selectedBranchId => _selectedBranchId;
  List<BranchModel> get branches => List.unmodifiable(_branches);
  String? get organizationId => _organizationId;

  bool get isAllBranches => _selectedBranchId == null || _selectedBranchId!.isEmpty;

  BranchModel? get selectedBranch {
    if (isAllBranches || _branches.isEmpty) return null;
    try {
      return _branches.firstWhere((b) => b.id == _selectedBranchId);
    } catch (_) {
      return null;
    }
  }

  void setOrganization(String orgId, List<BranchModel> branches) {
    _organizationId = orgId;
    _branches = branches;
    if (_selectedBranchId != null && !_branches.any((b) => b.id == _selectedBranchId)) {
      _selectedBranchId = null;
    }
    notifyListeners();
  }

  void selectBranch(String? branchId) {
    if (_selectedBranchId != branchId) {
      _selectedBranchId = branchId;
      notifyListeners();
    }
  }
}
