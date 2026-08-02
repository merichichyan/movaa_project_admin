import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../../salons/data/salon_model.dart';

class SalonResourcesTab extends StatefulWidget {
  final ApiClient apiClient;

  const SalonResourcesTab({super.key, required this.apiClient});

  @override
  State<SalonResourcesTab> createState() => _SalonResourcesTabState();
}

class _SalonResourcesTabState extends State<SalonResourcesTab> {
  List<SalonModel> _salons = [];
  List<Map<String, dynamic>> _resources = [];
  bool _isLoading = true;
  String? _selectedSalonId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchSalonsAndResources();
  }

  Future<void> _fetchSalonsAndResources() async {
    setState(() => _isLoading = true);
    try {
      final salonsRes = await widget.apiClient.dio.get('/salons');
      if (salonsRes.data is List) {
        _salons = (salonsRes.data as List).map((e) => SalonModel.fromJson(e as Map<String, dynamic>)).toList();
      }

      await _fetchResources();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorFormatter.format(e)), backgroundColor: AdminTheme.errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchResources() async {
    try {
      final url = _selectedSalonId != null && _selectedSalonId!.isNotEmpty
          ? '/salon-resources?salonId=$_selectedSalonId'
          : '/salon-resources';
      final response = await widget.apiClient.dio.get(url);
      if (response.data is List) {
        setState(() {
          _resources = (response.data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        });
      }
    } catch (e) {
      print('Error fetching resources: $e');
    }
  }

  Future<void> _deleteResource(String resourceId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardBg,
        title: const Text('Ջնջել Ռեսուրսը', style: TextStyle(color: AdminTheme.textPrimary)),
        content: const Text('Վստա՞հ եք, որ ցանկանում եք ջնջել այս ռեսուրսը։', style: TextStyle(color: AdminTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Չեղարկել')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.errorColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ջնջել', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await widget.apiClient.dio.delete('/salon-resources/$resourceId');
        _fetchResources();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ErrorFormatter.format(e)), backgroundColor: AdminTheme.errorColor),
          );
        }
      }
    }
  }

  Future<void> _toggleResourceStatus(String resourceId, bool currentStatus) async {
    try {
      await widget.apiClient.dio.post('/salon-resources/$resourceId/toggle', data: {'isActive': !currentStatus});
      _fetchResources();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorFormatter.format(e)), backgroundColor: AdminTheme.errorColor),
        );
      }
    }
  }

  void _showAddEditModal([Map<String, dynamic>? resource]) {
    final isEditing = resource != null;
    String? modalSalonId = isEditing
        ? resource['salonId']?.toString()
        : (_selectedSalonId ?? (_salons.isNotEmpty ? _salons.first.id : null));

    final nameController = TextEditingController(text: isEditing ? resource['name']?.toString() : '');
    final quantityController = TextEditingController(text: isEditing ? (resource['quantity']?.toString() ?? '1') : '1');
    final descriptionController = TextEditingController(text: isEditing ? resource['description']?.toString() : '');
    bool isActive = isEditing ? (resource['isActive'] == true) : true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            backgroundColor: AdminTheme.cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              isEditing ? 'Խմբագրել Ռեսուրսը' : 'Ավելացնել Նոր Ռեսուրս',
              style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Սրահ', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: modalSalonId,
                      dropdownColor: AdminTheme.cardBg,
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.store_rounded)),
                      items: _salons.map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (val) => setModalState(() => modalSalonId = val),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Ռեսուրսի Անվանում (օր.՝ Pedicure Chair)',
                        hintText: 'Pedicure Chair, Cosmetic Bed, Laser Machine...',
                        prefixIcon: Icon(Icons.chair_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Քանակ (Quantity)',
                        hintText: '1, 2, 5...',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Նկարագրություն (Ընտրովի)',
                        hintText: 'Լրացուցիչ նշումներ...',
                        prefixIcon: Icon(Icons.description_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        const Text('Կարգավիճակ (Ակտիվ)', style: TextStyle(color: AdminTheme.textPrimary, fontSize: 14)),
                        const Spacer(),
                        Switch(
                          value: isActive,
                          activeThumbColor: AdminTheme.accentColor,
                          onChanged: (val) => setModalState(() => isActive = val),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Չեղարկել', style: TextStyle(color: AdminTheme.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final name = nameController.text.trim();
                  final qty = int.tryParse(quantityController.text.trim()) ?? 1;

                  if (name.isEmpty || modalSalonId == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Խնդրում ենք լրացնել անվանումը և սրահը։')),
                    );
                    return;
                  }

                  final payload = {
                    'salonId': modalSalonId,
                    'name': name,
                    'quantity': qty,
                    'description': descriptionController.text.trim().isNotEmpty ? descriptionController.text.trim() : null,
                    'isActive': isActive,
                  };

                  try {
                    if (isEditing) {
                      await widget.apiClient.dio.put('/salon-resources/${resource['id']}', data: payload);
                    } else {
                      await widget.apiClient.dio.post('/salon-resources', data: payload);
                    }
                    Navigator.pop(ctx);
                    _fetchResources();
                  } catch (e) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(ErrorFormatter.format(e)), backgroundColor: AdminTheme.errorColor),
                    );
                  }
                },
                child: Text(isEditing ? 'Պահպանել' : 'Ավելացնել', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredResources = _resources.where((r) {
      if (_searchQuery.isEmpty) return true;
      final name = (r['name'] ?? '').toString().toLowerCase();
      final desc = (r['description'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase()) || desc.contains(_searchQuery.toLowerCase());
    }).toList();

    return Container(
      padding: const EdgeInsets.all(24),
      color: AdminTheme.darkBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Սրահի Ռեսուրսներ (Resources Management)',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Կառավարեք սրահների ֆիզիկական գույքը և սարքավորումները ամրագրումների համար',
                    style: TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _showAddEditModal(),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text('Ավելացնել Ռեսուրս', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Filters Row
          Row(
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _selectedSalonId,
                  dropdownColor: AdminTheme.cardBg,
                  decoration: const InputDecoration(
                    labelText: 'Ֆիլտրել ըստ սրահի',
                    prefixIcon: Icon(Icons.store_rounded),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Բոլոր Սրահները', overflow: TextOverflow.ellipsis),
                    ),
                    ..._salons.map((s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (val) {
                    setState(() => _selectedSalonId = val);
                    _fetchResources();
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Փնտրել ռեսուրս (օր.՝ Pedicure Chair, Bed...)...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Resources Table / Grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filteredResources.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.inventory_2_outlined, size: 64, color: AdminTheme.textSecondary),
                            SizedBox(height: 12),
                            Text('Ռեսուրսներ չեն գտնվել', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredResources.length,
                        itemBuilder: (ctx, index) {
                          final r = filteredResources[index];
                          final id = r['id']?.toString() ?? '';
                          final name = r['name']?.toString() ?? 'Ռեսուրս';
                          final qty = r['quantity'] ?? 0;
                          final desc = r['description']?.toString() ?? '';
                          final isActive = r['isActive'] == true;
                          final salonId = r['salonId']?.toString();
                          final salon = _salons.firstWhere(
                            (s) => s.id == salonId,
                            orElse: () => SalonModel(id: '', name: 'Անհայտ սրահ', address: '', phone: '', rating: 0, reviewCount: 0, isBlocked: false),
                          );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AdminTheme.cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AdminTheme.borderColor),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AdminTheme.accentColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.chair_rounded, color: AdminTheme.accentColor, size: 24),
                                ),
                                const SizedBox(width: 16),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AdminTheme.textPrimary),
                                          ),
                                          const SizedBox(width: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: isActive ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              isActive ? 'Ակտիվ' : 'Ոչ ակտիվ',
                                              style: TextStyle(
                                                color: isActive ? Colors.green : Colors.red,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Սրահ՝ ${salon.name}  •  Քանակ՝ $qty հատ',
                                        style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                                      ),
                                      if (desc.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(desc, style: TextStyle(fontSize: 12, color: AdminTheme.textSecondary.withValues(alpha: 0.8))),
                                      ],
                                    ],
                                  ),
                                ),

                                Switch(
                                  value: isActive,
                                  activeThumbColor: AdminTheme.accentColor,
                                  onChanged: (val) => _toggleResourceStatus(id, isActive),
                                ),
                                const SizedBox(width: 8),

                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, color: AdminTheme.accentColor),
                                  onPressed: () => _showAddEditModal(r),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: AdminTheme.errorColor),
                                  onPressed: () => _deleteResource(id),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
