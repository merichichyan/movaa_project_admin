import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../../../core/services/translation_service.dart';

class ServicesTab extends StatefulWidget {
  final ApiClient apiClient;

  const ServicesTab({super.key, required this.apiClient});

  @override
  State<ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends State<ServicesTab> {
  List<dynamic> _services = [];
  List<dynamic> _specialists = [];
  List<dynamic> _categories = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategoryFilter = 'Բոլորը';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _fetchServices(),
      _fetchSpecialists(),
      _fetchCategories(),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchServices() async {
    try {
      final res = await widget.apiClient.dio.get('/services', queryParameters: {'activeOnly': false});
      if (res.data is List) {
        _services = res.data as List;
      }
    } catch (_) {
      try {
        final res = await widget.apiClient.dio.get('/admin/services', queryParameters: {'activeOnly': false});
        if (res.data is List) {
          _services = res.data as List;
        }
      } catch (e) {
        debugPrint('Error fetching services: $e');
      }
    }
  }

  Future<void> _fetchSpecialists() async {
    try {
      final res = await widget.apiClient.dio.get('/specialists', queryParameters: {'activeOnly': false});
      if (res.data is List) {
        _specialists = res.data as List;
      }
    } catch (_) {
      try {
        final res = await widget.apiClient.dio.get('/admin/specialists', queryParameters: {'activeOnly': false});
        if (res.data is List) {
          _specialists = res.data as List;
        }
      } catch (_) {}
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final res = await widget.apiClient.dio.get('/categories');
      if (res.data is List) {
        _categories = res.data as List;
      }
    } catch (_) {}
  }

  List<dynamic> get _filteredServices {
    return _services.where((s) {
      final name = (s['name'] ?? s['nameHy'] ?? '').toString().toLowerCase();
      final cat = (s['category'] ?? '').toString();
      final matchesSearch = _searchQuery.isEmpty || name.contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategoryFilter == 'Բոլորը' || cat == _selectedCategoryFilter;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  String _getSpecialistName(String id) {
    final spec = _specialists.firstWhere(
      (sp) => sp['id'].toString() == id.toString(),
      orElse: () => null,
    );
    return spec != null ? (spec['name'] ?? spec['fullName'] ?? 'Մասնագետ').toString() : '—';
  }

  Future<void> _showAddEditServiceModal([Map<String, dynamic>? serviceToEdit]) async {
    final isEdit = serviceToEdit != null;
    final nameHyCtrl = TextEditingController(text: isEdit ? (serviceToEdit['nameHy'] ?? serviceToEdit['name'] ?? '') : '');
    final nameEnCtrl = TextEditingController(text: isEdit ? (serviceToEdit['nameEn'] ?? '') : '');
    final nameRuCtrl = TextEditingController(text: isEdit ? (serviceToEdit['nameRu'] ?? '') : '');
    final priceCtrl = TextEditingController(text: isEdit ? (serviceToEdit['price']?.toString() ?? '0') : '');
    final durationCtrl = TextEditingController(text: isEdit ? (serviceToEdit['durationMinutes']?.toString() ?? '30') : '30');
    final descCtrl = TextEditingController(text: isEdit ? (serviceToEdit['description'] ?? '') : '');

    String selectedCategory = isEdit ? (serviceToEdit['category'] ?? 'Վարսահարդարում').toString() : 'Վարսահարդարում';
    List<String> selectedSpecIds = isEdit ? List<String>.from(serviceToEdit['specialistIds'] ?? []) : [];
    bool isActive = isEdit ? (serviceToEdit['isActive'] == true) : true;
    bool isSaving = false;

    final availableCatNames = _categories.isNotEmpty
        ? _categories.map((c) => (c['nameHy'] ?? c['name'] ?? '').toString()).where((n) => n.isNotEmpty).toList()
        : ['Վարսահարդարում', 'Մատնահարդարում', 'Ոտնահարդարում', 'Դիմահարդարում', 'Կոսմետոլոգիա', 'Մերսում', 'Հոնքեր/Թարթիչներ'];

    if (!availableCatNames.contains(selectedCategory) && availableCatNames.isNotEmpty) {
      selectedCategory = availableCatNames.first;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return AlertDialog(
              backgroundColor: AdminTheme.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.design_services_rounded, color: AdminTheme.accentColor, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    isEdit ? 'Խմբագրել Ծառայությունը' : 'Ավելացնել Ծառայություն',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AdminTheme.textPrimary),
                  ),
                ],
              ),
              content: SizedBox(
                width: 600,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Service Name HY
                      TextField(
                        controller: nameHyCtrl,
                        style: const TextStyle(color: AdminTheme.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Ծառայության անվանում (Հայերեն - պարտադիր)',
                          hintText: 'Օր. Կանացի վարսահարդարում',
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Service Name EN & RU Row
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: nameEnCtrl,
                              style: const TextStyle(color: AdminTheme.textPrimary),
                              decoration: const InputDecoration(
                                labelText: 'Name (English)',
                                hintText: 'Women Hair Styling',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: nameRuCtrl,
                              style: const TextStyle(color: AdminTheme.textPrimary),
                              decoration: const InputDecoration(
                                labelText: 'Название (Русский)',
                                hintText: 'Женская укладка',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Category & Duration Row
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedCategory,
                              dropdownColor: AdminTheme.cardBg,
                              style: const TextStyle(color: AdminTheme.textPrimary),
                              decoration: const InputDecoration(labelText: 'Կատեգորիա'),
                              items: availableCatNames.map((c) {
                                return DropdownMenuItem(value: c, child: Text(c));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setModalState(() => selectedCategory = val);
                              },
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextField(
                              controller: durationCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: AdminTheme.textPrimary),
                              decoration: const InputDecoration(
                                labelText: 'Տևողություն (րոպե)',
                                hintText: '30',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Price
                      TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AdminTheme.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Գին (AMD / Դրամ)',
                          hintText: '5000',
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Description
                      TextField(
                        controller: descCtrl,
                        maxLines: 2,
                        style: const TextStyle(color: AdminTheme.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Նկարագրություն (ըստ ցանկության)',
                          hintText: 'Ծառայության համառոտ նկարագիրը...',
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Active Switch
                      SwitchListTile(
                        value: isActive,
                        activeThumbColor: AdminTheme.accentColor,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ակտիվ ծառայություն', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                        subtitle: const Text('Անջատելու դեպքում ծառայությունը կթաքցվի հավելվածից', style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary)),
                        onChanged: (val) => setModalState(() => isActive = val),
                      ),
                      const SizedBox(height: 16),

                      // Bi-directional Specialists Link Section
                      const Text(
                        'Կցված Մասնագետներ (Փոխկապակցված).',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AdminTheme.accentColor),
                      ),
                      const Text(
                        'Ընտրեք այն մասնագետներին, ովքեր մատուցում են այս ծառայությունը:',
                        style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary),
                      ),
                      const SizedBox(height: 10),

                      if (_specialists.isEmpty)
                        const Text('Հասանելի մասնագետներ չկան:', style: TextStyle(fontSize: 12, color: AdminTheme.textSecondary))
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _specialists.map((sp) {
                            final spId = sp['id'].toString();
                            final isSel = selectedSpecIds.contains(spId);
                            final spName = (sp['name'] ?? sp['fullName'] ?? 'Մասնագետ').toString();
                            final spTitle = (sp['jobTitle'] ?? sp['category'] ?? '').toString();
                            final labelText = spTitle.isNotEmpty ? '$spName ($spTitle)' : spName;

                            return FilterChip(
                              label: Text(labelText),
                              selected: isSel,
                              selectedColor: AdminTheme.accentColor.withValues(alpha: 0.2),
                              checkmarkColor: AdminTheme.accentColor,
                              backgroundColor: AdminTheme.cardBg,
                              side: BorderSide(color: isSel ? AdminTheme.accentColor : AdminTheme.borderColor),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                color: isSel ? AdminTheme.accentColor : AdminTheme.textPrimary,
                                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (val) {
                                setModalState(() {
                                  if (val) {
                                    selectedSpecIds.add(spId);
                                  } else {
                                    selectedSpecIds.remove(spId);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Չեղարկել'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameHyCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Ծառայության անվանումը պարտադիր է'), backgroundColor: AdminTheme.errorColor),
                            );
                            return;
                          }

                          setModalState(() => isSaving = true);
                          try {
                            final nameHy = nameHyCtrl.text.trim();
                            final nameEn = nameEnCtrl.text.trim().isNotEmpty
                                ? nameEnCtrl.text.trim()
                                : await TranslationService.translate(nameHy, targetLang: 'en', sourceLang: 'hy');
                            final nameRu = nameRuCtrl.text.trim().isNotEmpty
                                ? nameRuCtrl.text.trim()
                                : await TranslationService.translate(nameHy, targetLang: 'ru', sourceLang: 'hy');

                            final payload = {
                              'name': nameHy,
                              'nameHy': nameHy,
                              'nameEn': nameEn,
                              'nameRu': nameRu,
                              'price': double.tryParse(priceCtrl.text.trim()) ?? 0.0,
                              'durationMinutes': int.tryParse(durationCtrl.text.trim()) ?? 30,
                              'category': selectedCategory,
                              'description': descCtrl.text.trim(),
                              'specialistIds': selectedSpecIds,
                              'isActive': isActive,
                            };

                            if (isEdit) {
                              await widget.apiClient.dio.put('/services/${serviceToEdit['id']}', data: payload);
                            } else {
                              await widget.apiClient.dio.post('/services', data: payload);
                            }

                            if (mounted) {
                              Navigator.pop(ctx);
                              _loadInitialData();
                            }
                          } catch (e) {
                            if (mounted) {
                              setModalState(() => isSaving = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Պահպանման սխալ: ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.accentColor),
                  child: isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Պահպանել', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteService(Map<String, dynamic> service) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardBg,
        title: const Text('Ջնջե՞լ ծառայությունը', style: TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold)),
        content: Text('Վստա՞հ եք, որ ցանկանում եք ջնջել "${service['name']}" ծառայությունը:', style: const TextStyle(color: AdminTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Չեղարկել')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.errorColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ջնջել', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await widget.apiClient.dio.delete('/services/${service['id']}');
        _loadInitialData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ջնջման սխալ: ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredServices;
    final categoriesList = ['Բոլորը', ..._categories.map((c) => (c['nameHy'] ?? c['name'] ?? '').toString()).where((n) => n.isNotEmpty)];

    return Scaffold(
      backgroundColor: AdminTheme.darkBg,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ծառայություններ (Services)',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Կառավարեք ծառայություններն ու փոխկապակցված մասնագետներին (Ընդհանուր՝ ${_services.length})',
                        style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _showAddEditServiceModal(),
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: const Text('Ավելացնել Ծառայություն', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.accentColor,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Search & Category Filter Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: const TextStyle(color: AdminTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Փնտրել ծառայություն...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AdminTheme.textSecondary),
                      filled: true,
                      fillColor: AdminTheme.cardBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: AdminTheme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButton<String>(
                    value: categoriesList.contains(_selectedCategoryFilter) ? _selectedCategoryFilter : 'Բոլորը',
                    underline: const SizedBox(),
                    dropdownColor: AdminTheme.cardBg,
                    style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold),
                    items: categoriesList.map((cat) {
                      return DropdownMenuItem(value: cat, child: Text('Կատեգորիա: $cat'));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategoryFilter = val);
                    },
                  ),
                ),
                const SizedBox(width: 14),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: AdminTheme.accentColor),
                  onPressed: _loadInitialData,
                  tooltip: 'Թարմացնել',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Content Table
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.design_services_outlined, size: 64, color: AdminTheme.borderColor),
                              SizedBox(height: 12),
                              Text('Ծառայություններ չեն գտնվել', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16)),
                            ],
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: AdminTheme.cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AdminTheme.borderColor),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, color: AdminTheme.borderColor),
                              itemBuilder: (ctx, idx) {
                                final srv = filtered[idx];
                                final specIds = List<String>.from(srv['specialistIds'] ?? []);
                                final isActive = srv['isActive'] == true;

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AdminTheme.accentColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.content_cut_rounded, color: AdminTheme.accentColor, size: 22),
                                  ),
                                  title: Row(
                                    children: [
                                      Text(
                                        (srv['name'] ?? srv['nameHy'] ?? 'Ծառայություն').toString(),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AdminTheme.textPrimary),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AdminTheme.accentColor.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          (srv['category'] ?? 'General').toString(),
                                          style: const TextStyle(fontSize: 11, color: AdminTheme.accentColor, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Գին: ${srv['price']} AMD • Տևողություն: ${srv['durationMinutes']} րոպե',
                                          style: const TextStyle(fontSize: 12, color: AdminTheme.textSecondary),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Text('Կցված մասնագետներ: ', style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary, fontWeight: FontWeight.bold)),
                                            specIds.isEmpty
                                                ? const Text('Կցված մասնագետ չկա', style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic))
                                                : Expanded(
                                                    child: Wrap(
                                                      spacing: 4,
                                                      runSpacing: 4,
                                                      children: specIds.map((id) {
                                                        final specName = _getSpecialistName(id);
                                                        return Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                          decoration: BoxDecoration(
                                                            color: Colors.purple.withValues(alpha: 0.1),
                                                            borderRadius: BorderRadius.circular(6),
                                                            border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
                                                          ),
                                                          child: Text(
                                                            specName,
                                                            style: const TextStyle(fontSize: 10, color: Colors.purple, fontWeight: FontWeight.w600),
                                                          ),
                                                        );
                                                      }).toList(),
                                                    ),
                                                  ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isActive ? AdminTheme.successColor.withValues(alpha: 0.15) : Colors.grey.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          isActive ? 'Ակտիվ' : 'Անջատված',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? AdminTheme.successColor : Colors.grey),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor, size: 20),
                                        onPressed: () => _showAddEditServiceModal(srv),
                                        tooltip: 'Խմբագրել',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AdminTheme.errorColor, size: 20),
                                        onPressed: () => _deleteService(srv),
                                        tooltip: 'Ջնջել',
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
