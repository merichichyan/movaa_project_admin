import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../data/salon_model.dart';

class SalonsTab extends StatefulWidget {
  final ApiClient apiClient;

  const SalonsTab({super.key, required this.apiClient});

  @override
  State<SalonsTab> createState() => _SalonsTabState();
}

class _SalonsTabState extends State<SalonsTab> {
  List<SalonModel> _salons = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _statusFilter = 'All'; // All, Active, Blocked

  @override
  void initState() {
    super.initState();
    _fetchSalons();
  }

  Future<void> _fetchSalons() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.apiClient.dio.get('/api/admin/salons');
      final list = (response.data as List).map((e) => SalonModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _salons = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Սալոնների ցուցակը բեռնելիս սխալ․ $e'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleBlock(SalonModel salon) async {
    final newBlockedState = !salon.isBlocked;
    try {
      await widget.apiClient.dio.post(
        '/api/admin/salons/${salon.id}/block',
        data: {'isBlocked': newBlockedState},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newBlockedState ? '${salon.name} արգելափակվեց (օգտատերերի մոտ չի երևա)' : '${salon.name} արգելաբացվեց'),
            backgroundColor: newBlockedState ? AdminTheme.warningColor : AdminTheme.successColor,
          ),
        );
        _fetchSalons();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Արգելափակման սխալ․ $e'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showSalonModal({SalonModel? salon}) {
    final isEditing = salon != null;
    final nameController = TextEditingController(text: salon?.name ?? '');
    final addressController = TextEditingController(text: salon?.address ?? '');
    final phoneController = TextEditingController(text: salon?.phone ?? '');
    final emailController = TextEditingController(text: salon?.email ?? '');
    final descriptionController = TextEditingController(text: salon?.description ?? '');
    final logoUrlController = TextEditingController(text: salon?.logoUrl ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEditing ? 'Խմբագրել սալոնը' : 'Ստեղծել նոր սալոն'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Սալոնի անվանում *', prefixIcon: Icon(Icons.storefront)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Հասցե *', prefixIcon: Icon(Icons.location_on_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Հեռախոսահամար *', prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Էլ․ փոստ', prefixIcon: Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Նկարագրություն', prefixIcon: Icon(Icons.description_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: logoUrlController,
                decoration: const InputDecoration(labelText: 'Լոգոյի URL (Նկարի հղում)', prefixIcon: Icon(Icons.image_outlined)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Չեղարկել'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty || addressController.text.trim().isEmpty || phoneController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Խնդրում ենք լրացնել պարտադիր դաշտերը (Անվանում, Հասցե, Հեռախոս)')),
                );
                return;
              }

              final data = {
                'name': nameController.text.trim(),
                'address': addressController.text.trim(),
                'phone': phoneController.text.trim(),
                'email': emailController.text.trim().isNotEmpty ? emailController.text.trim() : null,
                'description': descriptionController.text.trim().isNotEmpty ? descriptionController.text.trim() : null,
                'logoUrl': logoUrlController.text.trim().isNotEmpty ? logoUrlController.text.trim() : null,
              };

              Navigator.pop(ctx);

              try {
                if (isEditing) {
                  await widget.apiClient.dio.put('/api/admin/salons/${salon.id}', data: data);
                } else {
                  await widget.apiClient.dio.post('/api/admin/salons', data: data);
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEditing ? 'Սալոնը թարմացվեց' : 'Նոր սալոնը հաջողությամբ ստեղծվեց'),
                      backgroundColor: AdminTheme.successColor,
                    ),
                  );
                  _fetchSalons();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Սխալ․ $e'),
                      backgroundColor: AdminTheme.errorColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.accentColor),
            child: Text(isEditing ? 'Թարմացնել' : 'Ստեղծել', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSalonDetailsDialog(SalonModel salon) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.storefront, color: AdminTheme.accentColor),
            const SizedBox(width: 12),
            Expanded(child: Text(salon.name)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('ID', salon.id),
              _detailRow('Անվանում', salon.name),
              _detailRow('Հասցե', salon.address),
              _detailRow('Հեռախոս', salon.phone),
              _detailRow('Էլ․ փոստ', salon.email ?? '—'),
              _detailRow('Նկարագրություն', salon.description ?? '—'),
              _detailRow('Վարկանիշ', '${salon.rating} (${salon.reviewCount} կարծիք)'),
              _detailRow('Կարգավիճակ', salon.isBlocked ? 'Արգելափակված (Թաքցված)' : 'Ակտիվ (Երևում է)'),
              _detailRow('Ստեղծման ամսաթիվ', salon.createdAt ?? '—'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Փակել'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AdminTheme.textPrimary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  List<SalonModel> get _filteredSalons {
    return _salons.where((salon) {
      final matchesQuery = salon.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          salon.address.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          salon.phone.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_statusFilter == 'Active') {
        return matchesQuery && !salon.isBlocked;
      } else if (_statusFilter == 'Blocked') {
        return matchesQuery && salon.isBlocked;
      }
      return matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSalons;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Սալոնների Կառավարում',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Ընդհանուր՝ ${_salons.length} սալոն',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showSalonModal(),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('ՍՏԵՂԾԵԼ ՆՈՐ ՍԱԼՈՆ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.refresh, color: AdminTheme.accentColor),
                onPressed: _fetchSalons,
                tooltip: 'Թարմացնել ցուցակը',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filter
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: const InputDecoration(
                    hintText: 'Որոնել ըստ անվան, հասցեի կամ հեռախոսի...',
                    prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'All', label: Text('Բոլորը')),
                  ButtonSegment(value: 'Active', label: Text('Ակտիվ')),
                  ButtonSegment(value: 'Blocked', label: Text('Արգելափակված')),
                ],
                selected: {_statusFilter},
                onSelectionChanged: (set) => setState(() => _statusFilter = set.first),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Content List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Սալոններ չեն գտնվել',
                          style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16),
                        ),
                      )
                    : Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AdminTheme.borderColor),
                          itemBuilder: (ctx, i) {
                            final salon = filtered[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: salon.isBlocked
                                    ? AdminTheme.errorColor.withOpacity(0.2)
                                    : AdminTheme.accentColor.withOpacity(0.2),
                                child: Icon(
                                  salon.isBlocked ? Icons.store_outlined : Icons.storefront,
                                  color: salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    salon.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: Colors.amber, size: 16),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${salon.rating}',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${salon.address} • ${salon.phone}',
                                style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: salon.isBlocked
                                          ? AdminTheme.errorColor.withOpacity(0.2)
                                          : AdminTheme.successColor.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      salon.isBlocked ? 'Արգելափակված' : 'Ակտիվ',
                                      style: TextStyle(
                                        color: salon.isBlocked ? AdminTheme.errorColor : AdminTheme.successColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // View Info
                                  IconButton(
                                    icon: const Icon(Icons.info_outline, color: AdminTheme.textSecondary),
                                    onPressed: () => _showSalonDetailsDialog(salon),
                                    tooltip: 'Տեսնել տվյալները',
                                  ),
                                  // Edit Salon
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor),
                                    onPressed: () => _showSalonModal(salon: salon),
                                    tooltip: 'Խմբագրել',
                                  ),
                                  // Block / Unblock Toggle
                                  IconButton(
                                    icon: Icon(
                                      salon.isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                                      color: salon.isBlocked ? AdminTheme.successColor : AdminTheme.errorColor,
                                    ),
                                    onPressed: () => _toggleBlock(salon),
                                    tooltip: salon.isBlocked ? 'Արգելաբացել' : 'Արգելափակել',
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
