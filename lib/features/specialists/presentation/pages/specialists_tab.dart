import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../data/specialist_model.dart';

class SpecialistsTab extends StatefulWidget {
  final ApiClient apiClient;

  const SpecialistsTab({super.key, required this.apiClient});

  @override
  State<SpecialistsTab> createState() => _SpecialistsTabState();
}

class _SpecialistsTabState extends State<SpecialistsTab> {
  List<SpecialistModel> _specialists = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _statusFilter = 'All'; // All, Active, Blocked

  @override
  void initState() {
    super.initState();
    _fetchSpecialists();
  }

  Future<void> _fetchSpecialists() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.apiClient.dio.get('/specialists');
      final list = (response.data as List).map((e) => SpecialistModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _specialists = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Մասնագետների ցուցակը բեռնելիս սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleBlock(SpecialistModel specialist) async {
    final newBlockedState = !specialist.isBlocked;
    try {
      await widget.apiClient.dio.post(
        '/specialists/${specialist.id}/block',
        data: {'isBlocked': newBlockedState},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newBlockedState ? '${specialist.name} արգելափակվեց (օգտատերերի մոտ չի երևա)' : '${specialist.name} արգելաբացվեց'),
            backgroundColor: newBlockedState ? AdminTheme.warningColor : AdminTheme.successColor,
          ),
        );
        _fetchSpecialists();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Արգելափակման սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showSpecialistModal({SpecialistModel? specialist}) {
    final isEditing = specialist != null;
    final nameController = TextEditingController(text: specialist?.name ?? '');
    final categoryController = TextEditingController(text: specialist?.category ?? '');
    final phoneController = TextEditingController(text: specialist?.phone ?? '');
    final emailController = TextEditingController(text: specialist?.email ?? '');
    final salonNameController = TextEditingController(text: specialist?.salonName ?? '');
    final avatarUrlController = TextEditingController(text: specialist?.avatarUrl ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEditing ? 'Խմբագրել մասնագետին' : 'Ստեղծել նոր մասնագետ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Անուն Ազգանուն *', prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: const InputDecoration(labelText: 'Մասնագիտություն (Category) *', prefixIcon: Icon(Icons.category_outlined)),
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
                controller: salonNameController,
                decoration: const InputDecoration(labelText: 'Սալոնի անվանում (կամ Անկախ)', prefixIcon: Icon(Icons.storefront_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avatarUrlController,
                decoration: const InputDecoration(labelText: 'Նկարի URL (Avatar URL)', prefixIcon: Icon(Icons.image_outlined)),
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
              if (nameController.text.trim().isEmpty || categoryController.text.trim().isEmpty || phoneController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Խնդրում ենք լրացնել պարտադիր դաշտերը (Անուն, Մասնագիտություն, Հեռախոս)')),
                );
                return;
              }

              final data = {
                'name': nameController.text.trim(),
                'category': categoryController.text.trim(),
                'phone': phoneController.text.trim(),
                'email': emailController.text.trim().isNotEmpty ? emailController.text.trim() : null,
                'salonName': salonNameController.text.trim().isNotEmpty ? salonNameController.text.trim() : null,
                'avatarUrl': avatarUrlController.text.trim().isNotEmpty ? avatarUrlController.text.trim() : null,
              };

              Navigator.pop(ctx);

              try {
                if (isEditing) {
                  await widget.apiClient.dio.put('/specialists/${specialist.id}', data: data);
                } else {
                  await widget.apiClient.dio.post('/specialists', data: data);
                }

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEditing ? 'Մասնագետի տվյալները թարմացվեցին' : 'Նոր մասնագետը հաջողությամբ ստեղծվեց'),
                      backgroundColor: AdminTheme.successColor,
                    ),
                  );
                  _fetchSpecialists();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Սխալ․ ${ErrorFormatter.format(e)}'),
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

  void _showSpecialistDetailsDialog(SpecialistModel specialist) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AdminTheme.accentColor.withOpacity(0.2),
              child: Text(specialist.name.isNotEmpty ? specialist.name[0].toUpperCase() : 'S'),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(specialist.name)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('ID', specialist.id),
              _detailRow('Անուն', specialist.name),
              _detailRow('Մասնագիտություն', specialist.category),
              _detailRow('Հեռախոս', specialist.phone),
              _detailRow('Էլ․ փոստ', specialist.email ?? '—'),
              _detailRow('Սալոն', specialist.salonName ?? 'Անկախ մասնագետ'),
              _detailRow('Վարկանիշ', '${specialist.rating} (${specialist.reviewCount} կարծիք)'),
              _detailRow('Կարգավիճակ', specialist.isBlocked ? 'Արգելափակված (Թաքցված)' : 'Ակտիվ (Երևում է)'),
              _detailRow('Ստեղծման ամսաթիվ', specialist.createdAt ?? '—'),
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

  List<SpecialistModel> get _filteredSpecialists {
    return _specialists.where((sp) {
      final matchesQuery = sp.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sp.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sp.phone.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_statusFilter == 'Active') {
        return matchesQuery && !sp.isBlocked;
      } else if (_statusFilter == 'Blocked') {
        return matchesQuery && sp.isBlocked;
      }
      return matchesQuery;
    }).toList();
  }

  Widget _buildStatusFilterToggle() {
    final options = [
      {'value': 'All', 'label': 'Բոլորը'},
      {'value': 'Active', 'label': 'Ակտիվ'},
      {'value': 'Blocked', 'label': 'Արգելափակված'},
    ];

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminTheme.darkBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = _statusFilter == opt['value'];
          return InkWell(
            onTap: () => setState(() => _statusFilter = opt['value']!),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AdminTheme.accentColor : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                opt['label']!,
                style: TextStyle(
                  color: isSelected ? Colors.white : AdminTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSpecialists;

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
                    'Մասնագետների Կառավարում',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Ընդհանուր՝ ${_specialists.length} մասնագետ',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showSpecialistModal(),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('ՍՏԵՂԾԵԼ ՆՈՐ ՄԱՍՆԱԳԵՏ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.refresh, color: AdminTheme.accentColor),
                onPressed: _fetchSpecialists,
                tooltip: 'Թարմացնել ցուցակը',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filters
          Row(
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: const InputDecoration(
                    hintText: 'Որոնել ըստ անվան, մասնագիտության կամ հեռախոսի...',
                    prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              _buildStatusFilterToggle(),
            ],
          ),
          const SizedBox(height: 20),

          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Մասնագետներ չեն գտնվել',
                          style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16),
                        ),
                      )
                    : Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AdminTheme.borderColor),
                          itemBuilder: (ctx, i) {
                            final sp = filtered[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: sp.isBlocked
                                    ? AdminTheme.errorColor.withOpacity(0.2)
                                    : AdminTheme.accentColor.withOpacity(0.2),
                                child: Text(
                                  sp.name.isNotEmpty ? sp.name[0].toUpperCase() : 'S',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: sp.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    sp.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AdminTheme.accentColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      sp.category,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AdminTheme.accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${sp.phone} • ${sp.salonName ?? "Անկախ մասնագետ"}',
                                style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: sp.isBlocked
                                          ? AdminTheme.errorColor.withOpacity(0.2)
                                          : AdminTheme.successColor.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      sp.isBlocked ? 'Արգելափակված' : 'Ակտիվ',
                                      style: TextStyle(
                                        color: sp.isBlocked ? AdminTheme.errorColor : AdminTheme.successColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // View Details
                                  IconButton(
                                    icon: const Icon(Icons.info_outline, color: AdminTheme.textSecondary),
                                    onPressed: () => _showSpecialistDetailsDialog(sp),
                                    tooltip: 'Տեսնել տվյալները',
                                  ),
                                  // Edit Specialist
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor),
                                    onPressed: () => _showSpecialistModal(specialist: sp),
                                    tooltip: 'Խմբագրել',
                                  ),
                                  // Block / Unblock Toggle
                                  IconButton(
                                    icon: Icon(
                                      sp.isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                                      color: sp.isBlocked ? AdminTheme.successColor : AdminTheme.errorColor,
                                    ),
                                    onPressed: () => _toggleBlock(sp),
                                    tooltip: sp.isBlocked ? 'Արգելաբացել' : 'Արգելափակել',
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
