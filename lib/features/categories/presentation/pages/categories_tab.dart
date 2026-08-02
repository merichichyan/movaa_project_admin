import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../../../core/services/translation_service.dart';
import '../../data/category_model.dart';

class CategoriesTab extends StatefulWidget {
  final ApiClient apiClient;

  const CategoriesTab({super.key, required this.apiClient});

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  List<CategoryModel> _categories = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.apiClient.dio.get('/categories');
      final list = (response.data as List).map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _categories = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Կատեգորիաները բեռնելիս սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    try {
      await widget.apiClient.dio.delete('/categories/${category.id}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${category.nameHy} կատեգորիան ջնջվեց'),
            backgroundColor: AdminTheme.successColor,
          ),
        );
        _fetchCategories();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ջնջման սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showCategoryModal({CategoryModel? category}) {
    final isEditing = category != null;

    final nameHyController = TextEditingController(text: category?.nameHy ?? '');
    final nameEnController = TextEditingController(text: category?.nameEn ?? '');
    final nameRuController = TextEditingController(text: category?.nameRu ?? '');
    final displayOrderController = TextEditingController(text: category != null ? '${category.displayOrder}' : '${_categories.length + 1}');

    String selectedIcon = category?.iconName ?? 'content_cut_rounded';
    bool isActive = category?.isActive ?? true;
    bool isTranslating = false;
    bool isSubmitting = false;

    final availableIcons = [
      {'name': 'content_cut_rounded', 'label': '✂️ Վարսավիր (Cut)'},
      {'name': 'auto_fix_high_rounded', 'label': '💅 Մատնահարդար (Nails)'},
      {'name': 'face_retouching_natural_rounded', 'label': '💄 Գեղեցկություն (Beauty)'},
      {'name': 'content_cut_outlined', 'label': '💈 Barber Shop'},
      {'name': 'spa_rounded', 'label': '🧖‍♀️ Սպա / Մասաժ'},
      {'name': 'health_and_safety_rounded', 'label': '🩺 Կոսմետոլոգիա'},
      {'name': 'grid_view_rounded', 'label': '✨ Ընդհանուր'},
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AdminTheme.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AdminTheme.accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.category_rounded, color: AdminTheme.accentColor, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'Խմբագրել Կատեգորիան' : 'Ավելացնել Նոր Կատեգորիա',
                style: const TextStyle(color: AdminTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('ԵՌԱԼԵԶՈՒ ԱՆՎԱՆՈՒՄՆԵՐԸ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8)),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: isTranslating
                            ? null
                            : () async {
                                setModalState(() => isTranslating = true);
                                try {
                                  if (nameHyController.text.trim().isNotEmpty) {
                                    nameEnController.text = await TranslationService.translate(nameHyController.text.trim(), targetLang: 'en', sourceLang: 'hy');
                                    nameRuController.text = await TranslationService.translate(nameHyController.text.trim(), targetLang: 'ru', sourceLang: 'hy');
                                  }
                                } catch (_) {
                                } finally {
                                  setModalState(() => isTranslating = false);
                                }
                              },
                        icon: isTranslating
                            ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AdminTheme.accentColor))
                            : const Icon(Icons.auto_awesome, size: 14, color: AdminTheme.accentColor),
                        label: const Text('⚡ Ավտո-Թարգմանել', style: TextStyle(fontSize: 11, color: AdminTheme.accentColor, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameHyController,
                    decoration: const InputDecoration(labelText: 'Անվանումը (🇦🇲 Հայերեն) *', prefixIcon: Icon(Icons.translate)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameEnController,
                    decoration: const InputDecoration(labelText: 'Name (🇬🇧 English)', prefixIcon: Icon(Icons.language)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameRuController,
                    decoration: const InputDecoration(labelText: 'Название (🇷🇺 Русский)', prefixIcon: Icon(Icons.language)),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: AdminTheme.borderColor),
                  const SizedBox(height: 12),
                  const Text('ԻԿՈՆԻ ԸՆՏՐՈՒԹՅՈՒՆ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, letterSpacing: 0.8)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableIcons.map((ic) {
                      final isSelected = selectedIcon == ic['name'];
                      return ChoiceChip(
                        label: Text(ic['label']!),
                        selected: isSelected,
                        selectedColor: AdminTheme.accentColor,
                        backgroundColor: AdminTheme.darkBg,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : AdminTheme.textSecondary, fontSize: 12),
                        onSelected: (selected) {
                          if (selected) setModalState(() => selectedIcon = ic['name']!);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: displayOrderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Ցուցադրման Հերթականություն (Order)', prefixIcon: Icon(Icons.format_list_numbered_rounded)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Row(
                        children: [
                          const Text('Ակտիվ է', style: TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold)),
                          Switch(
                            value: isActive,
                            activeThumbColor: AdminTheme.accentColor,
                            onChanged: (val) => setModalState(() => isActive = val),
                          ),
                        ],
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
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (nameHyController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Խնդրում ենք լրացնել հայերեն անվանումը')),
                        );
                        return;
                      }

                      setModalState(() => isSubmitting = true);

                      final data = {
                        'nameHy': nameHyController.text.trim(),
                        'nameEn': nameEnController.text.trim().isNotEmpty ? nameEnController.text.trim() : nameHyController.text.trim(),
                        'nameRu': nameRuController.text.trim().isNotEmpty ? nameRuController.text.trim() : nameHyController.text.trim(),
                        'iconName': selectedIcon,
                        'displayOrder': int.tryParse(displayOrderController.text.trim()) ?? 1,
                        'isActive': isActive,
                      };

                      try {
                        if (isEditing) {
                          await widget.apiClient.dio.put('/categories/${category.id}', data: data);
                        } else {
                          await widget.apiClient.dio.post('/categories', data: data);
                        }

                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isEditing ? 'Կատեգորիան թարմացվեց' : 'Նոր կատեգորիան ավելացվեց'),
                              backgroundColor: AdminTheme.successColor,
                            ),
                          );
                          _fetchCategories();
                        }
                      } catch (e) {
                        setModalState(() => isSubmitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Սխալ․ ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.accentColor),
              child: Text(isEditing ? 'Պահպանել' : 'Ավելացնել', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  List<CategoryModel> get _filteredCategories {
    return _categories.where((c) {
      final query = _searchQuery.toLowerCase();
      return c.nameHy.toLowerCase().contains(query) ||
          c.nameEn.toLowerCase().contains(query) ||
          c.nameRu.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCategories;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ծառայությունների Կատեգորիաներ',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Ընդհանուր՝ ${_categories.length} կատեգորիա (Frontend-ում ցուցադրվող)',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showCategoryModal(),
                icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white),
                label: const Text('ԱՎԵԼԱՑՆԵԼ ԿԱՏԵԳՈՐԻԱ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.refresh, color: AdminTheme.accentColor),
                onPressed: _fetchCategories,
                tooltip: 'Թարմացնել ցուցակը',
              ),
            ],
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: 340,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: const InputDecoration(
                hintText: 'Որոնել կատեգորիաներ...',
                prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filtered.isEmpty
                    ? const Center(child: Text('Կատեգորիաներ չեն գտնվել', style: TextStyle(color: AdminTheme.textSecondary)))
                    : Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AdminTheme.borderColor),
                          itemBuilder: (ctx, i) {
                            final cat = filtered[i];
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AdminTheme.accentColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.category_rounded, color: AdminTheme.accentColor, size: 22),
                              ),
                              title: Row(
                                children: [
                                  Text(cat.nameHy, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(width: 10),
                                  Text('(${cat.nameEn} / ${cat.nameRu})', style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 12)),
                                ],
                              ),
                              subtitle: Text('Order: ${cat.displayOrder} • Icon: ${cat.iconName}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor),
                                    onPressed: () => _showCategoryModal(category: cat),
                                    tooltip: 'Խմբագրել',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: AdminTheme.errorColor),
                                    onPressed: () => _deleteCategory(cat),
                                    tooltip: 'Ջնջել',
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
