import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../../../core/services/translation_service.dart';
import '../../../../core/utils/image_picker_helper.dart';
import '../../../../core/utils/social_helper.dart';
import '../../../specialists/data/social_link_model.dart' show SocialLinkModel;
import '../../data/salon_model.dart';
class SalonsTab extends StatefulWidget {
  final ApiClient apiClient;

  const SalonsTab({super.key, required this.apiClient});

  @override
  State<SalonsTab> createState() => _SalonsTabState();
}

class _SalonsTabState extends State<SalonsTab> {
  List<SalonModel> _salons = [];
  List<dynamic> _dbCategories = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _statusFilter = 'All'; // All, Active, Blocked

  String _fixImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') && !trimmed.contains('localhost')) {
      return trimmed.replaceFirst('http://', 'https://');
    }
    return trimmed;
  }

  @override
  void initState() {
    super.initState();
    _fetchSalons();
    _fetchDbCategories();
  }

  Future<void> _fetchDbCategories() async {
    try {
      final response = await widget.apiClient.dio.get('/categories');
      if (mounted && response.data is List) {
        setState(() {
          _dbCategories = response.data as List;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchSalons() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.apiClient.dio.get('/salons');
      final list = (response.data as List).map((e) => SalonModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _salons = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Սրահների ցուցակը բեռնելիս սխալ․ ${ErrorFormatter.format(e)}'),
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
        '/salons/${salon.id}/block',
        data: {'isBlocked': newBlockedState},
      );
      if (!newBlockedState && salon.phone.isNotEmpty) {
        try {
          await widget.apiClient.dio.post('/unblock-phone', data: {'phone': salon.phone});
        } catch (_) {}
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newBlockedState ? '${salon.name} արգելափակվեց (օգտատերերի մոտ չի երևա)' : '${salon.name} հաջողությամբ արգելաբացվեց (սխալ փորձերի հաշվիչը ռեսեթ եղավ 0)'),
            backgroundColor: newBlockedState ? AdminTheme.warningColor : AdminTheme.successColor,
          ),
        );
        _fetchSalons();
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

  Future<void> _showSalonModal({SalonModel? salon}) async {
    if (_dbCategories.isEmpty) {
      await _fetchDbCategories();
    }
    final isEditing = salon != null;
    
    // 1. Trilingual Name Controllers
    final nameHyController = TextEditingController(text: salon?.nameHy ?? salon?.name ?? '');
    final nameEnController = TextEditingController(text: salon?.nameEn ?? '');
    final nameRuController = TextEditingController(text: salon?.nameRu ?? '');

    // 2. Trilingual Address Controllers
    final addressHyController = TextEditingController(text: salon?.addressHy ?? salon?.address ?? '');
    final addressEnController = TextEditingController(text: salon?.addressEn ?? '');
    final addressRuController = TextEditingController(text: salon?.addressRu ?? '');

    // 3. Trilingual Owner Name Controllers
    final ownerNameHyController = TextEditingController(text: salon?.ownerName ?? '');
    final ownerNameEnController = TextEditingController();
    final ownerNameRuController = TextEditingController();

    // 4. Trilingual Description Controllers
    final descriptionHyController = TextEditingController(text: salon?.description ?? '');
    final descriptionEnController = TextEditingController();
    final descriptionRuController = TextEditingController();

    final phoneController = TextEditingController(text: salon?.phone ?? '');
    final emailController = TextEditingController(text: salon?.email ?? '');
    final workingHoursController = TextEditingController(text: '09:00 - 20:00');
    final ownerPhoneController = TextEditingController(text: salon?.ownerPhone ?? '');
    final taxIdController = TextEditingController(text: salon?.taxId ?? '');
    String? logoBase64OrUrl = salon?.logoUrl;

    String activeLang = 'hy';
    bool isTranslating = false;

    final categories = _dbCategories.isNotEmpty
        ? _dbCategories.map((c) => (c['nameHy'] ?? c['name'] ?? '').toString()).where((s) => s.isNotEmpty).toList()
        : [
            'Վարսավիրանոց',
            'Մատնահարդարում',
            'Գեղեցկության սրահ',
            'Տղամարդկանց սրահ',
            'Սպա և Մասաժ',
            'Կոսմետոլոգիա',
          ];

    String selectedCategory = (salon != null && (salon.category?.isNotEmpty ?? false)) ? salon.category! : categories.first;

    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          TextEditingController activeNameController;
          TextEditingController activeAddressController;
          TextEditingController activeOwnerNameController;
          TextEditingController activeDescController;
          String langHintSuffix = '';

          if (activeLang == 'en') {
            activeNameController = nameEnController;
            activeAddressController = addressEnController;
            activeOwnerNameController = ownerNameEnController;
            activeDescController = descriptionEnController;
            langHintSuffix = '(🇬🇧 English)';
          } else if (activeLang == 'ru') {
            activeNameController = nameRuController;
            activeAddressController = addressRuController;
            activeOwnerNameController = ownerNameRuController;
            activeDescController = descriptionRuController;
            langHintSuffix = '(🇷🇺 Русский)';
          } else {
            activeNameController = nameHyController;
            activeAddressController = addressHyController;
            activeOwnerNameController = ownerNameHyController;
            activeDescController = descriptionHyController;
            langHintSuffix = '(🇦🇲 Հայերեն)';
          }

          Widget buildLangChip(String langCode, String label) {
            final isSelected = activeLang == langCode;
            return InkWell(
              onTap: () => setModalState(() => activeLang = langCode),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AdminTheme.accentColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AdminTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            );
          }

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Container(
              width: 880,
              constraints: const BoxConstraints(maxWidth: 900, maxHeight: 840),
              decoration: BoxDecoration(
                color: AdminTheme.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AdminTheme.borderColor, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Modal Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AdminTheme.accentGradientStart.withValues(alpha: 0.15),
                          AdminTheme.accentGradientEnd.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      border: const Border(bottom: BorderSide(color: AdminTheme.borderColor)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AdminTheme.accentGradientStart, AdminTheme.accentGradientEnd],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Խմբագրել Սրահի Պրոֆիլը' : 'Գրանցել Նոր Սրահ (Fresha Business Onboarding)',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Լրացրեք սրահի եռալեզու (🇦🇲/🇬🇧/🇷🇺) պաշտոնական տվյալները',
                                style: TextStyle(fontSize: 12, color: AdminTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: AdminTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),

                  // Modal Form Body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // TRILINGUAL LANGUAGE SELECTOR TABS & AUTO-TRANSLATE BUTTON
                          Row(
                            children: [
                              const Text(
                                'ՏՎՅԱԼՆԵՐԻ ԼԵԶՈՒՆ (MULTI-LANG TABS)',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                              ),
                              const Spacer(),
                              // Language Tabs
                              Container(
                                height: 36,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: AdminTheme.darkBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AdminTheme.borderColor),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    buildLangChip('hy', '🇦🇲 Հայերեն'),
                                    buildLangChip('en', '🇬🇧 English'),
                                    buildLangChip('ru', '🇷🇺 Русский'),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Auto-Translate Action Button (Translates Name, Address, Owner Name, Description)
                              OutlinedButton.icon(
                                onPressed: isTranslating
                                    ? null
                                    : () async {
                                        setModalState(() {
                                          isTranslating = true;
                                        });
                                        try {
                                          final targetLangs = activeLang == 'hy'
                                              ? ['en', 'ru']
                                              : (activeLang == 'en' ? ['hy', 'ru'] : ['hy', 'en']);

                                          final nameMap = {'hy': nameHyController, 'en': nameEnController, 'ru': nameRuController};
                                          final addressMap = {'hy': addressHyController, 'en': addressEnController, 'ru': addressRuController};
                                          final ownerMap = {'hy': ownerNameHyController, 'en': ownerNameEnController, 'ru': ownerNameRuController};
                                          final descMap = {'hy': descriptionHyController, 'en': descriptionEnController, 'ru': descriptionRuController};

                                          for (var target in targetLangs) {
                                            // 1. Name
                                            if (nameMap[activeLang]!.text.trim().isNotEmpty) {
                                              nameMap[target]!.text = await TranslationService.translate(
                                                nameMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                            // 2. Address
                                            if (addressMap[activeLang]!.text.trim().isNotEmpty) {
                                              addressMap[target]!.text = await TranslationService.translate(
                                                addressMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                            // 3. Owner Name
                                            if (ownerMap[activeLang]!.text.trim().isNotEmpty) {
                                              ownerMap[target]!.text = await TranslationService.translate(
                                                ownerMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                            // 4. Description
                                            if (descMap[activeLang]!.text.trim().isNotEmpty) {
                                              descMap[target]!.text = await TranslationService.translate(
                                                descMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                          }

                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('✨ Բոլոր դաշտերը (Անուն, Հասցե, Տիրոջ անուն, Նկարագրություն) ավտո-թարգմանվեցին!'),
                                              backgroundColor: AdminTheme.successColor,
                                            ),
                                          );
                                        } catch (e) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Թարգմանության սխալ․ $e'), backgroundColor: AdminTheme.errorColor),
                                          );
                                        } finally {
                                          setModalState(() {
                                            isTranslating = false;
                                          });
                                        }
                                      },
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AdminTheme.accentColor),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: isTranslating
                                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AdminTheme.accentColor))
                                    : const Icon(Icons.auto_awesome, size: 16, color: AdminTheme.accentColor),
                                label: const Text(
                                  '⚡ Ավտո-Թարգմանել (Բոլորը)',
                                  style: TextStyle(fontSize: 11, color: AdminTheme.accentColor, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          const Divider(color: AdminTheme.borderColor),
                          const SizedBox(height: 16),

                          // Category Selector Chips
                          const Text(
                            'ԳՈՐԾՈՒՆԵՈՒԹՅԱՆ ՏԵՍԱԿԸ (CATEGORY)',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, letterSpacing: 1),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: categories.map((cat) {
                              final isSelected = selectedCategory == cat;
                              return ChoiceChip(
                                label: Text(cat),
                                selected: isSelected,
                                selectedColor: AdminTheme.accentColor,
                                backgroundColor: AdminTheme.darkBg,
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.white : AdminTheme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                                side: BorderSide(
                                  color: isSelected ? AdminTheme.accentColor : AdminTheme.borderColor,
                                ),
                                onSelected: (selected) {
                                  if (selected) {
                                    setModalState(() {
                                      selectedCategory = cat;
                                    });
                                  }
                                },
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 24),
                          const Divider(color: AdminTheme.borderColor),
                          const SizedBox(height: 16),

                          // Two Column Grid for Desktop
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Left Column: Business & Contact Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ՍՐԱՀԻ ՏՎՅԱԼՆԵՐ $langHintSuffix',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                                    ),
                                    const SizedBox(height: 12),
                                    // 1. Trilingual Name Input
                                    TextField(
                                      controller: activeNameController,
                                      decoration: InputDecoration(
                                        labelText: 'Սրահի անվանում $langHintSuffix *',
                                        hintText: 'օր․ Beauty Loft Yerevan',
                                        prefixIcon: const Icon(Icons.storefront_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: phoneController,
                                      decoration: const InputDecoration(
                                        labelText: 'Սրահի հեռախոսահամար *',
                                        hintText: '+374 10 000000',
                                        prefixIcon: Icon(Icons.phone_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: emailController,
                                      decoration: const InputDecoration(
                                        labelText: 'Էլ․ փոստ (Email)',
                                        hintText: 'info@beautyloft.am',
                                        prefixIcon: Icon(Icons.email_outlined),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 20),

                              // Right Column: Address & Schedule
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ՏԵՂԱԴԻՐՔ ԵՎ ԱՇԽԱՏԱՆՔԱՅԻՆ ԺԱԺԵՐ $langHintSuffix',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                                    ),
                                    const SizedBox(height: 12),
                                    // 2. Trilingual Address Input
                                    TextField(
                                      controller: activeAddressController,
                                      decoration: InputDecoration(
                                        labelText: 'Հասցե (Քաղաք, Փողոց, Շենք) $langHintSuffix *',
                                        hintText: 'ք․ Երևան, Աբովյան 15',
                                        prefixIcon: const Icon(Icons.location_on_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: workingHoursController,
                                      decoration: const InputDecoration(
                                        labelText: 'Աշխատանքային ժամեր',
                                        hintText: '09:00 - 20:00 (Ամեն օր)',
                                        prefixIcon: Icon(Icons.access_time_rounded),
                                      ),
                                    ),
                                    const SizedBox(height: 14),

                                    // Base64 Logo File Upload Button
                                    InkWell(
                                      onTap: () async {
                                        final base64Image = await ImagePickerHelper.pickImageAsBase64();
                                        if (base64Image != null) {
                                          setModalState(() {
                                            logoBase64OrUrl = base64Image;
                                          });
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: AdminTheme.darkBg,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: AdminTheme.borderColor),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.cloud_upload_outlined, color: AdminTheme.accentColor, size: 22),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    logoBase64OrUrl != null && logoBase64OrUrl!.isNotEmpty
                                                        ? 'Լոգոն ընտրված է'
                                                        : 'Վերբեռնել Սրահի Լոգոն',
                                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                                                  ),
                                                  const Text(
                                                    'Ընտրել նկարը համակարգչից (PNG, JPG, WEBP)',
                                                    style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(Icons.attach_file_rounded, color: AdminTheme.textSecondary, size: 18),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          const Divider(color: AdminTheme.borderColor),
                          const SizedBox(height: 16),

                          // OWNER & LEGAL BUSINESS SECTION
                          Text(
                            'ՍԵՓԱԿԱՆԱՏԵՐ ԵՎ ԻՐԱՎԱԲԱՆԱԿԱՆ ՏՎՅԱԼՆԵՐ (OWNER & LEGAL) $langHintSuffix',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              // 3. Trilingual Owner Name Input
                              Expanded(
                                child: TextField(
                                  controller: activeOwnerNameController,
                                  decoration: InputDecoration(
                                    labelText: 'Սեփականատիրոջ անուն $langHintSuffix',
                                    hintText: 'օր․ Անի Մարտիրոսյան',
                                    prefixIcon: const Icon(Icons.person_outline),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: TextField(
                                  controller: ownerPhoneController,
                                  decoration: const InputDecoration(
                                    labelText: 'Տիրոջ հեռախոս',
                                    hintText: 'օր․ +374 77 123456',
                                    prefixIcon: Icon(Icons.phone_android_outlined),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: TextField(
                                  controller: taxIdController,
                                  decoration: const InputDecoration(
                                    labelText: 'ՀՎՀՀ (Tax ID)',
                                    hintText: 'օր․ 01234567',
                                    prefixIcon: Icon(Icons.badge_outlined),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Live Base64 / Network Logo Preview Box
                          if (logoBase64OrUrl != null && logoBase64OrUrl!.trim().isNotEmpty)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AdminTheme.darkBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AdminTheme.accentColor.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: logoBase64OrUrl!.startsWith('data:image/')
                                        ? Image.memory(
                                            base64Decode(logoBase64OrUrl!.split(',').last),
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              width: 48,
                                              height: 48,
                                              color: AdminTheme.borderColor,
                                              child: const Icon(Icons.broken_image, color: AdminTheme.errorColor, size: 24),
                                            ),
                                          )
                                        : Image.network(
                                            _fixImageUrl(logoBase64OrUrl!),
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              width: 48,
                                              height: 48,
                                              color: AdminTheme.borderColor,
                                              child: const Icon(Icons.broken_image, color: AdminTheme.errorColor, size: 24),
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 14),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Լոգոյի նախադիտում (Base64 Logo Ready)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                                        Text('Նկարը պատրաստ է սերվերի /logos ֆոլդերում պահվելու', style: TextStyle(fontSize: 11, color: AdminTheme.successColor)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: AdminTheme.errorColor),
                                    onPressed: () {
                                      setModalState(() {
                                        logoBase64OrUrl = null;
                                      });
                                    },
                                    tooltip: 'Ջնջել նկարը',
                                  ),
                                ],
                              ),
                            ),

                          const SizedBox(height: 16),

                          // 4. Trilingual Description Input
                          Text(
                            'ՍՐԱՀԻ ՆԿԱՐԱԳՐՈՒԹՅՈՒՆ ԵՎ ԾԱՌԱՅՈՒԹՅՈՒՆՆԵՐ $langHintSuffix',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: activeDescController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Նկարագրություն $langHintSuffix',
                              hintText: 'Նկարագրեք սրահի մատուցած ծառայությունները, առավելությունները...',
                              alignLabelWithHint: true,
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 30),
                                child: Icon(Icons.description_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Modal Footer Actions
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: AdminTheme.darkBg,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                      border: Border(top: BorderSide(color: AdminTheme.borderColor)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            side: const BorderSide(color: AdminTheme.borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Չեղարկել', style: TextStyle(color: AdminTheme.textSecondary)),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AdminTheme.accentGradientStart, AdminTheme.accentGradientEnd],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AdminTheme.accentColor.withValues(alpha: 0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    final primaryName = nameHyController.text.trim().isNotEmpty
                                        ? nameHyController.text.trim()
                                        : (nameEnController.text.trim().isNotEmpty
                                            ? nameEnController.text.trim()
                                            : nameRuController.text.trim());

                                    final primaryAddress = addressHyController.text.trim().isNotEmpty
                                        ? addressHyController.text.trim()
                                        : (addressEnController.text.trim().isNotEmpty
                                            ? addressEnController.text.trim()
                                            : addressRuController.text.trim());

                                    final primaryOwnerName = ownerNameHyController.text.trim().isNotEmpty
                                        ? ownerNameHyController.text.trim()
                                        : (ownerNameEnController.text.trim().isNotEmpty
                                            ? ownerNameEnController.text.trim()
                                            : ownerNameRuController.text.trim());

                                    if (primaryName.isEmpty ||
                                        primaryAddress.isEmpty ||
                                        phoneController.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Խնդրում ենք լրացնել պարտադիր դաշտերը (Անվանում, Հասցե, Հեռախոս)'),
                                          backgroundColor: AdminTheme.warningColor,
                                        ),
                                      );
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                    });

                                    final data = {
                                      'name': primaryName,
                                      'nameHy': nameHyController.text.trim().isNotEmpty ? nameHyController.text.trim() : primaryName,
                                      'nameEn': nameEnController.text.trim().isNotEmpty ? nameEnController.text.trim() : null,
                                      'nameRu': nameRuController.text.trim().isNotEmpty ? nameRuController.text.trim() : null,
                                      'address': primaryAddress,
                                      'addressHy': addressHyController.text.trim().isNotEmpty ? addressHyController.text.trim() : primaryAddress,
                                      'addressEn': addressEnController.text.trim().isNotEmpty ? addressEnController.text.trim() : null,
                                      'addressRu': addressRuController.text.trim().isNotEmpty ? addressRuController.text.trim() : null,
                                      'phone': phoneController.text.trim(),
                                      'email': emailController.text.trim().isNotEmpty ? emailController.text.trim() : null,
                                      'description': descriptionHyController.text.trim().isNotEmpty ? descriptionHyController.text.trim() : (descriptionEnController.text.trim().isNotEmpty ? descriptionEnController.text.trim() : descriptionRuController.text.trim()),
                                      'descriptionHy': descriptionHyController.text.trim().isNotEmpty ? descriptionHyController.text.trim() : null,
                                      'descriptionEn': descriptionEnController.text.trim().isNotEmpty ? descriptionEnController.text.trim() : null,
                                      'descriptionRu': descriptionRuController.text.trim().isNotEmpty ? descriptionRuController.text.trim() : null,
                                      'category': selectedCategory,
                                      'workingHours': workingHoursController.text.trim().isNotEmpty ? workingHoursController.text.trim() : null,
                                      'logoUrl': logoBase64OrUrl != null && logoBase64OrUrl!.trim().isNotEmpty ? logoBase64OrUrl : null,
                                      'ownerName': primaryOwnerName.isNotEmpty ? primaryOwnerName : null,
                                      'ownerNameHy': ownerNameHyController.text.trim().isNotEmpty ? ownerNameHyController.text.trim() : (primaryOwnerName.isNotEmpty ? primaryOwnerName : null),
                                      'ownerNameEn': ownerNameEnController.text.trim().isNotEmpty ? ownerNameEnController.text.trim() : (primaryOwnerName.isNotEmpty ? primaryOwnerName : null),
                                      'ownerNameRu': ownerNameRuController.text.trim().isNotEmpty ? ownerNameRuController.text.trim() : (primaryOwnerName.isNotEmpty ? primaryOwnerName : null),
                                      'ownerPhone': ownerPhoneController.text.trim().isNotEmpty ? ownerPhoneController.text.trim() : null,
                                      'taxId': taxIdController.text.trim().isNotEmpty ? taxIdController.text.trim() : null,
                                    };

                                    try {
                                      if (isEditing) {
                                        await widget.apiClient.dio.put('/salons/${salon.id}', data: data);
                                      } else {
                                        await widget.apiClient.dio.post('/salons', data: data);
                                      }

                                      if (mounted) {
                                        Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(isEditing ? 'Սրահի պրոֆիլը թարմացվեց' : 'Նոր սրահը հաջողությամբ գրանցվեց'),
                                            backgroundColor: AdminTheme.successColor,
                                          ),
                                        );
                                        _fetchSalons();
                                      }
                                    } catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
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
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(isEditing ? Icons.save_rounded : Icons.add_business_rounded, color: Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        isEditing ? 'ՊԱՀՊԱՆԵԼ' : 'ԳՐԱՆՑԵԼ ՍՐԱՀԸ',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSalonDetailsDialog(SalonModel salon) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 580),
          decoration: BoxDecoration(
            color: AdminTheme.cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AdminTheme.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Header Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AdminTheme.accentGradientStart.withValues(alpha: 0.2),
                      AdminTheme.accentGradientEnd.withValues(alpha: 0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  border: const Border(bottom: BorderSide(color: AdminTheme.borderColor)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Icon Avatar Badge
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AdminTheme.accentGradientStart, AdminTheme.accentGradientEnd],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AdminTheme.accentColor.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 14),
                        // Title & Subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                salon.name,
                                style: const TextStyle(
                                  color: AdminTheme.textPrimary,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_outlined, color: AdminTheme.textSecondary, size: 14),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      salon.address.isNotEmpty ? salon.address : 'Հասցեն նշված չէ',
                                      style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Close Icon
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, color: AdminTheme.textSecondary, size: 22),
                          hoverColor: Colors.white.withValues(alpha: 0.1),
                          splashRadius: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Badges Row (Status & Activation)
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        // Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: (salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: (salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor).withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                salon.isBlocked ? 'Արգելափակված' : 'Ակտիվ',
                                style: TextStyle(
                                  color: salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Activation Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: (salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: (salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor).withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                salon.isActivated ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                                size: 14,
                                color: salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                salon.isActivated ? 'Ակտիվացված է' : 'Չակտիվացված (Սպասում է)',
                                style: TextStyle(
                                  color: salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section 1: Contact Details
                      _buildDialogSectionHeader('Կոնտակտային տվյալներ', Icons.contact_phone_outlined),
                      const SizedBox(height: 10),
                      _buildDialogInfoGroup([
                        _buildDialogTile(Icons.phone_outlined, 'Հեռախոս', salon.phone),
                        _buildDialogTile(Icons.email_outlined, 'Էլ․ փոստ', salon.email ?? '—'),
                        _buildDialogTile(Icons.location_on_outlined, 'Հասցե', salon.address),
                      ]),
                      const SizedBox(height: 18),

                      // Section 2: Owner & Tax Info
                      _buildDialogSectionHeader('Սեփականատեր և Իրավաբանական', Icons.business_center_outlined),
                      const SizedBox(height: 10),
                      _buildDialogInfoGroup([
                        _buildDialogTile(Icons.person_outline_rounded, 'Սեփականատեր', salon.ownerName ?? '—'),
                        _buildDialogTile(Icons.phone_iphone_rounded, 'Տիրոջ հեռախոս', salon.ownerPhone ?? '—'),
                        _buildDialogTile(Icons.receipt_long_outlined, 'ՀՎՀՀ / Tax ID', salon.taxId ?? '—'),
                      ]),
                      const SizedBox(height: 18),

                      // Section 3: Description (if exists)
                      if (salon.description != null && salon.description!.trim().isNotEmpty) ...[
                        _buildDialogSectionHeader('Նկարագրություն', Icons.notes_rounded),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AdminTheme.surfaceBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AdminTheme.borderColor),
                          ),
                          child: Text(
                            salon.description!,
                            style: const TextStyle(
                              color: AdminTheme.textPrimary,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Section 4: System Data (ID, Activation, Created Date)
                      _buildDialogSectionHeader('Համակարգային տվյալներ', Icons.info_outline_rounded),
                      const SizedBox(height: 10),
                      _buildDialogInfoGroup([
                        _buildDialogTile(
                          salon.isActivated ? Icons.verified_user_rounded : Icons.pending_actions_rounded,
                          'Ակտիվացում',
                          salon.isActivated ? 'Ակտիվացված է (Onboarded)' : 'Չակտիվացված (Սպասում է ակտիվացման)',
                        ),
                        _buildDialogIdTile(context, 'ID', salon.id),
                        _buildDialogTile(Icons.calendar_today_outlined, 'Ստեղծման ամսաթիվ', _formatFormattedDate(salon.createdAt)),
                      ]),
                    ],
                  ),
                ),
              ),

              // Bottom Action Buttons
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AdminTheme.borderColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Փակել'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminTheme.accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog(SalonModel salon) {
    if (!salon.isActivated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Գաղտնաբառի փոփոխումն անհնար է․ սրահն ակտիվացված չէ'),
          backgroundColor: AdminTheme.warningColor,
        ),
      );
      return;
    }
    final passwordController = TextEditingController();
    bool isObscured = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Փոխել գաղտնաբառը - ${salon.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Մուտքագրեք սրահի նոր գաղտնաբառը (նվազագույնը 6 նիշ)․'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: isObscured,
                decoration: InputDecoration(
                  labelText: 'Նոր գաղտնաբառ',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(isObscured ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () {
                      setDialogState(() {
                        isObscured = !isObscured;
                      });
                    },
                    tooltip: isObscured ? 'Ցուցադրել գաղտնաբառը' : 'Թաքցնել գաղտնաբառը',
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Չեղարկել'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPass = passwordController.text.trim();
                if (newPass.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Գաղտնաբառը պետք է լինի առնվազն 6 նիշ')),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  await widget.apiClient.dio.post(
                    '/salons/${salon.id}/password',
                    data: {'newPassword': newPass},
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Գաղտնաբառը հաջողությամբ փոխվեց ${salon.name} սրահի համար'),
                        backgroundColor: AdminTheme.successColor,
                      ),
                    );
                    _fetchSalons();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Գաղտնաբառը փոխելիս սխալ․ ${ErrorFormatter.format(e)}'),
                        backgroundColor: AdminTheme.errorColor,
                      ),
                    );
                  }
                }
              },
              child: const Text('Պահպանել'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AdminTheme.accentColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: AdminTheme.accentColor,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider(color: AdminTheme.borderColor, height: 1)),
      ],
    );
  }

  Widget _buildDialogInfoGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AdminTheme.surfaceBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      child: Column(
        children: List.generate(children.length, (index) {
          final isLast = index == children.length - 1;
          return Column(
            children: [
              children[index],
              if (!isLast) const Divider(height: 1, color: AdminTheme.borderColor, indent: 14, endIndent: 14),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildDialogTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AdminTheme.textSecondary),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: AdminTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '—',
              style: const TextStyle(
                color: AdminTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogIdTile(BuildContext context, String label, String idValue) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.fingerprint_rounded, size: 18, color: AdminTheme.textSecondary),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: AdminTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              idValue,
              style: const TextStyle(
                color: AdminTheme.textPrimary,
                fontSize: 12,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Պատճենել ID-ն',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Clipboard.setData(ClipboardData(text: idValue));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ID-ն պատճենված է clipboard-ում'),
                    duration: Duration(seconds: 2),
                    backgroundColor: AdminTheme.accentColor,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AdminTheme.cardBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminTheme.borderColor),
                ),
                child: const Icon(Icons.copy_rounded, size: 14, color: AdminTheme.accentColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFormattedDate(String? raw) {
    if (raw == null || raw.isEmpty || raw == '—') return '—';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final year = dt.year;
      final month = dt.month.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$day.$month.$year • $hour:$minute';
    } catch (_) {
      return raw;
    }
  }

  List<SalonModel> get _filteredSalons {
    return _salons.where((salon) {
      final matchesQuery = salon.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          salon.address.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          salon.phone.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_statusFilter == 'Activated') {
        return matchesQuery && salon.isActivated && !salon.isBlocked;
      } else if (_statusFilter == 'Unactivated') {
        return matchesQuery && !salon.isActivated && !salon.isBlocked;
      } else if (_statusFilter == 'Blocked') {
        return matchesQuery && salon.isBlocked;
      }
      return matchesQuery;
    }).toList();
  }

  Widget _buildStatusFilterToggle() {
    final options = [
      {'value': 'All', 'label': 'Բոլորը'},
      {'value': 'Activated', 'label': 'Ակտիվացված'},
      {'value': 'Unactivated', 'label': 'Չակտիվացված'},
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
                    'Սրահների Կառավարում',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Ընդհանուր՝ ${_salons.length} սրահ',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showSalonModal(),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('ՍՏԵՂԾԵԼ ՆՈՐ ՍՐԱՀ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
              SizedBox(
                width: 340,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: const InputDecoration(
                    hintText: 'Որոնել ըստ անվան, հասցեի կամ հեռախոսի...',
                    prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              _buildStatusFilterToggle(),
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
                          'Սրահներ չեն գտնվել',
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
                                    ? AdminTheme.errorColor.withValues(alpha: 0.2)
                                    : AdminTheme.accentColor.withValues(alpha: 0.2),
                                child: Icon(
                                  salon.isBlocked ? Icons.store_outlined : Icons.storefront,
                                  color: salon.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                ),
                              ),
                              title: Text(
                                salon.name,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                              ),
                              subtitle: Text(
                                '${salon.address} • ${salon.phone}',
                                style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Activation Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: (salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: (salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor).withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          salon.isActivated ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                                          size: 13,
                                          color: salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          salon.isActivated ? 'Ակտիվացված' : 'Չակտիվացված',
                                          style: TextStyle(
                                            color: salon.isActivated ? AdminTheme.successColor : AdminTheme.warningColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Block Status Badge
                                  if (salon.isBlocked)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                        color: AdminTheme.errorColor.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Արգելափակված',
                                        style: TextStyle(
                                          color: AdminTheme.errorColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 12),
                                  // Branches Management
                                  IconButton(
                                    icon: const Icon(Icons.storefront_outlined, color: AdminTheme.primaryColor),
                                    onPressed: () => _showSalonBranchesDialog(salon),
                                    tooltip: 'Մասնաճյուղեր (Branches)',
                                  ),
                                  // Social Links
                                  IconButton(
                                    icon: const Icon(Icons.share_rounded, color: Color(0xFF29A9EA)),
                                    onPressed: () => _showAdminSalonSocialLinksDialog(salon),
                                    tooltip: 'Սոց. Հղումներ',
                                  ),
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
                                  // Change Password
                                  IconButton(
                                    icon: Icon(
                                      Icons.key_rounded,
                                      color: salon.isActivated
                                          ? AdminTheme.warningColor
                                          : AdminTheme.textSecondary.withValues(alpha: 0.3),
                                    ),
                                    onPressed: salon.isActivated ? () => _showChangePasswordDialog(salon) : null,
                                    tooltip: salon.isActivated
                                        ? 'Փոխել գաղտնաբառը'
                                        : 'Գաղտնաբառի փոփոխումն անհնար է (Սրահն ակտիվացված չէ)',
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

  // ─── ADMIN SOCIAL LINKS DIALOG ─────────────────────────────────────────────

  Future<void> _showAdminSalonSocialLinksDialog(SalonModel salon) async {
    List<SocialLinkModel> links = [];

    // Load existing links
    try {
      final res = await widget.apiClient.dio.get('/salons/${salon.id}/social-links');
      if (res.data is List) {
        links = (res.data as List).map((e) => SocialLinkModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (e) {
      debugPrint('Error loading social links: $e');
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
            child: Container(
              width: 560,
              constraints: const BoxConstraints(maxWidth: 580, maxHeight: 700),
              decoration: BoxDecoration(
                color: AdminTheme.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AdminTheme.borderColor, width: 1.5),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 12)),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF29A9EA).withValues(alpha: 0.12),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      border: const Border(bottom: BorderSide(color: AdminTheme.borderColor)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF29A9EA).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.share_rounded, color: Color(0xFF29A9EA), size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Սոց. Հղումներ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                              Text(salon.name, style: const TextStyle(fontSize: 12, color: AdminTheme.textSecondary)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AdminTheme.textSecondary, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  // Links List
                  Expanded(
                    child: links.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.share_rounded, size: 48, color: AdminTheme.borderColor),
                                const SizedBox(height: 12),
                                const Text('Սոց. հղումներ չկան', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 14)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: links.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final link = links[i];
                              final color = SocialHelper.getBrandColor(link.platform);
                              return Container(
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: color.withValues(alpha: 0.25)),
                                ),
                                child: ListTile(
                                  leading: Container(
                                    width: 36, height: 36,
                                    decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
                                    child: Icon(SocialHelper.getIconData(link.platform), color: color, size: 18),
                                  ),
                                  title: Text(SocialHelper.getDisplayName(link.platform), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
                                  subtitle: Text(link.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AdminTheme.textSecondary)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                        color: color,
                                        onPressed: () => launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                        color: AdminTheme.errorColor,
                                        onPressed: () async {
                                          try {
                                            await widget.apiClient.dio.delete('/salons/${salon.id}/social-links/${link.id}');
                                            setDialogState(() => links.removeWhere((l) => l.id == link.id));
                                          } catch (e) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Ջնջման սխալ: ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  // Add new link button
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _AdminAddSalonSocialLinkWidget(
                      onAdd: (url, platform) async {
                        try {
                          final res = await widget.apiClient.dio.post(
                            '/salons/${salon.id}/social-links',
                            data: {
                              'url': url,
                              if (platform != null) 'platform': SocialHelper.platformToString(platform),
                            },
                          );
                          if (res.data != null) {
                            final newLink = SocialLinkModel.fromJson(Map<String, dynamic>.from(res.data as Map));
                            setDialogState(() => links.add(newLink));
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Ավելացման սխալ: ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSalonBranchesDialog(SalonModel salon) async {
    List<dynamic> branches = [];
    bool isLoadingBranches = true;

    Future<void> loadBranches(StateSetter setDialogState) async {
      try {
        dynamic res;
        try {
          res = await widget.apiClient.dio.get('/salons/${salon.id}/branches');
        } catch (_) {
          res = await widget.apiClient.dio.get('/admin/salons/${salon.id}/branches');
        }
        if (res.data is List) {
          setDialogState(() {
            branches = res.data as List;
            isLoadingBranches = false;
          });
        } else {
          setDialogState(() => isLoadingBranches = false);
        }
      } catch (e) {
        if (mounted) setDialogState(() => isLoadingBranches = false);
      }
    }

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (isLoadingBranches) {
              loadBranches(setDialogState);
            }

            return Dialog(
              backgroundColor: AdminTheme.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                width: 780,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storefront_outlined, color: AdminTheme.accentColor, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Մասնաճյուղեր (Branches) - ${salon.name}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await _showAddEditBranchModal(salon: salon);
                            setDialogState(() => isLoadingBranches = true);
                          },
                          icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                          label: const Text('Ավելացնել Մասնաճյուղ', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminTheme.accentColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.close, color: AdminTheme.textSecondary),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isLoadingBranches)
                      const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                    else if (branches.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        alignment: Alignment.center,
                        child: const Column(
                          children: [
                            Icon(Icons.store_outlined, size: 48, color: AdminTheme.textSecondary),
                            SizedBox(height: 12),
                            Text('Այս սրահն ունի 0 մասնաճյուղ: Ավելացրեք առաջին մասնաճյուղը:', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 13)),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: SingleChildScrollView(
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2),
                              1: FlexColumnWidth(2.5),
                              2: FlexColumnWidth(1.5),
                              3: FlexColumnWidth(1.5),
                              4: FlexColumnWidth(2),
                              5: IntrinsicColumnWidth(),
                            },
                            children: [
                              TableRow(
                                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AdminTheme.borderColor))),
                                children: ['Անվանում', 'Հասցե/Տեղանք', 'Հեռախոս', 'Ժամեր', 'Կատեգորիաներ', 'Գործողություն'].map((h) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                    child: Text(h, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AdminTheme.textSecondary)),
                                  );
                                }).toList(),
                              ),
                              ...branches.map((b) {
                                final bMap = b as Map<String, dynamic>;
                                final catsRaw = bMap['categories'] ?? bMap['categoriesJson'] ?? bMap['CategoriesJson'];
                                List<dynamic> cats = [];
                                if (catsRaw is List) {
                                  cats = catsRaw;
                                } else if (catsRaw is String && catsRaw.startsWith('[')) {
                                  try { cats = jsonDecode(catsRaw); } catch (_) {}
                                }

                                return TableRow(
                                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AdminTheme.borderColor))),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                      child: Text(bMap['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AdminTheme.textPrimary)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                      child: Text(bMap['address']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: AdminTheme.textPrimary)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                      child: Text(bMap['phone']?.toString() ?? '—', style: const TextStyle(fontSize: 12, color: AdminTheme.textPrimary)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                      child: Text(bMap['workingHours']?.toString() ?? '09:00 - 18:00', style: const TextStyle(fontSize: 12, color: AdminTheme.textPrimary)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                      child: Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: cats.map((c) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: AdminTheme.accentColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                                            child: Text(c.toString(), style: const TextStyle(fontSize: 10, color: AdminTheme.accentColor, fontWeight: FontWeight.w600)),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor, size: 18),
                                          onPressed: () async {
                                            await _showAddEditBranchModal(salon: salon, branch: bMap);
                                            setDialogState(() => isLoadingBranches = true);
                                          },
                                          tooltip: 'Խմբագրել',
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, color: AdminTheme.errorColor, size: 18),
                                          onPressed: () async {
                                            try {
                                              try {
                                                await widget.apiClient.dio.delete('/branches/${bMap['id']}');
                                              } catch (_) {
                                                await widget.apiClient.dio.delete('/admin/branches/${bMap['id']}');
                                              }
                                              setDialogState(() => isLoadingBranches = true);
                                            } catch (e) {
                                              if (mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Ջնջման սխալ: ${ErrorFormatter.format(e)}'), backgroundColor: AdminTheme.errorColor),
                                                );
                                              }
                                            }
                                          },
                                          tooltip: 'Ջնջել',
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddEditBranchModal({required SalonModel salon, Map<String, dynamic>? branch}) async {
    final isEdit = branch != null;
    final nameCtrl = TextEditingController(text: isEdit ? branch['name']?.toString() : '');
    final addressCtrl = TextEditingController(text: isEdit ? branch['address']?.toString() : salon.address);
    final phoneCtrl = TextEditingController(text: isEdit ? branch['phone']?.toString() : salon.phone);
    final hoursCtrl = TextEditingController(text: isEdit ? branch['workingHours']?.toString() : '09:00 - 18:00');

    List<String> selectedCategories = [];
    if (isEdit) {
      final catsRaw = branch['categories'] ?? branch['categoriesJson'] ?? branch['CategoriesJson'];
      if (catsRaw is List) {
        selectedCategories = catsRaw.map((e) => e.toString()).toList();
      } else if (catsRaw is String && catsRaw.startsWith('[')) {
        try {
          selectedCategories = (jsonDecode(catsRaw) as List).map((e) => e.toString()).toList();
        } catch (_) {}
      }
    }

    final availableCategories = _dbCategories.isNotEmpty
        ? _dbCategories.map((c) => (c['nameHy'] ?? c['name'] ?? '').toString()).where((s) => s.isNotEmpty).toList()
        : ['Մատնահարդարում', 'Ոտնահարդարում', 'Մազերի խնամք', 'Հոնքերի լամինացիա', 'Դիմահարդարում', 'Մերսում', 'Կոսմետոլոգիա'];

    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: AdminTheme.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isEdit ? 'Խմբագրել Մասնաճյուղը' : 'Ավելացնել Մասնաճյուղ',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: const TextStyle(color: AdminTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Մասնաճյուղի անվանում (օրինակ՝ Կոմիտասի մասնաճյուղ)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressCtrl,
                      style: const TextStyle(color: AdminTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Հասցե/Տեղանք (օրինակ՝ Կոմիտաս 15, Երևան)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      style: const TextStyle(color: AdminTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Հեռախոսահամար'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hoursCtrl,
                      style: const TextStyle(color: AdminTheme.textPrimary),
                      decoration: const InputDecoration(labelText: 'Աշխատանքային ժամեր (օրինակ՝ 09:00 - 20:00)'),
                    ),
                    const SizedBox(height: 16),
                    const Text('Հասանելի Կատեգորիաներ / Ծառայություններ այս մասնաճյուղում:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AdminTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: availableCategories.map((catName) {
                        final isChecked = selectedCategories.contains(catName);
                        return FilterChip(
                          label: Text(catName),
                          selected: isChecked,
                          selectedColor: AdminTheme.accentColor.withValues(alpha: 0.25),
                          checkmarkColor: AdminTheme.accentColor,
                          labelStyle: TextStyle(
                            color: isChecked ? AdminTheme.accentColor : AdminTheme.textPrimary,
                            fontWeight: isChecked ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                          onSelected: (val) {
                            setModalState(() {
                              if (val) {
                                selectedCategories.add(catName);
                              } else {
                                selectedCategories.remove(catName);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Չեղարկել'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty || addressCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Անվանումը և հասցեն պարտադիր են'), backgroundColor: AdminTheme.errorColor),
                            );
                            return;
                          }
                          setModalState(() => isSaving = true);
                          try {
                            final payload = {
                              'name': nameCtrl.text.trim(),
                              'address': addressCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                              'workingHours': hoursCtrl.text.trim(),
                              'categories': selectedCategories,
                            };
                            if (isEdit) {
                              try {
                                await widget.apiClient.dio.put('/branches/${branch['id']}', data: payload);
                              } catch (_) {
                                await widget.apiClient.dio.put('/admin/branches/${branch['id']}', data: payload);
                              }
                            } else {
                              try {
                                await widget.apiClient.dio.post('/salons/${salon.id}/branches', data: payload);
                              } catch (_) {
                                await widget.apiClient.dio.post('/admin/salons/${salon.id}/branches', data: payload);
                              }
                            }
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            if (context.mounted) {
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
}

class _AdminAddSalonSocialLinkWidget extends StatefulWidget {
  final Future<void> Function(String url, SocialPlatform? platform) onAdd;
  const _AdminAddSalonSocialLinkWidget({required this.onAdd});

  @override
  State<_AdminAddSalonSocialLinkWidget> createState() => _AdminAddSalonSocialLinkWidgetState();
}

class _AdminAddSalonSocialLinkWidgetState extends State<_AdminAddSalonSocialLinkWidget> {
  final _urlController = TextEditingController();
  SocialPlatform? _detectedPlatform;
  bool _isAdding = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(color: AdminTheme.borderColor),
        const SizedBox(height: 8),
        const Text(
          'ԱՎԵԼԱՑՆԵԼ ՆՈՐ ՀՂՈՒՄ',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, letterSpacing: 0.5),
        ),
        const SizedBox(height: 8),
        // Platform chips
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: SocialPlatform.values.map((p) {
            final selected = _detectedPlatform == p;
            final color = SocialHelper.getBrandColor(p);
            return GestureDetector(
              onTap: () => setState(() => _detectedPlatform = p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: selected ? color.withValues(alpha: 0.2) : AdminTheme.inputBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? color : AdminTheme.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(SocialHelper.getIconData(p), color: selected ? color : AdminTheme.textSecondary, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      SocialHelper.getDisplayName(p),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                        color: selected ? color : AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                style: const TextStyle(fontSize: 13, color: AdminTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'https://...',
                  hintStyle: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  prefixIcon: const Icon(Icons.link, size: 18, color: AdminTheme.textSecondary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  filled: true,
                  fillColor: AdminTheme.inputBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AdminTheme.accentColor)),
                ),
                onChanged: (val) {
                  final platform = SocialHelper.detectPlatform(val);
                  setState(() => _detectedPlatform = platform);
                },
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 42,
              child: ElevatedButton(
                onPressed: _isAdding
                    ? null
                    : () async {
                        final rawUrl = _urlController.text.trim();
                        if (rawUrl.isEmpty) return;
                        setState(() => _isAdding = true);
                        await widget.onAdd(rawUrl, _detectedPlatform);
                        if (mounted) {
                          setState(() {
                            _isAdding = false;
                            _urlController.clear();
                            _detectedPlatform = null;
                          });
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: _isAdding
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Ավելացնել', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
