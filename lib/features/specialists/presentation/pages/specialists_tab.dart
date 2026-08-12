import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../../../core/utils/social_helper.dart';
import '../../../../core/services/translation_service.dart';
import '../../../../core/utils/image_picker_helper.dart';
import '../../data/specialist_model.dart';
import '../../data/social_link_model.dart';
import '../../../salons/data/salon_model.dart';

class SpecialistsTab extends StatefulWidget {
  final ApiClient apiClient;

  const SpecialistsTab({super.key, required this.apiClient});

  @override
  State<SpecialistsTab> createState() => _SpecialistsTabState();
}

class _SpecialistsTabState extends State<SpecialistsTab> {
  List<SpecialistModel> _specialists = [];
  List<SalonModel> _salons = [];
  List<dynamic> _dbCategories = [];
  List<dynamic> _phoneRequests = [];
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
    _fetchSpecialists();
    _fetchSalons();
    _fetchDbCategories();
    _fetchPhoneRequests();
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

  Future<void> _fetchSalons() async {
    try {
      final response = await widget.apiClient.dio.get('/salons');
      final list = (response.data as List).map((e) => SalonModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _salons = list;
      });
    } catch (_) {}
  }

  Future<void> _fetchPhoneRequests() async {
    try {
      final response = await widget.apiClient.dio.get('/specialist-phone-requests');
      if (mounted && response.data is List) {
        setState(() {
          _phoneRequests = response.data as List;
        });
      }
    } catch (_) {

    }
  }

  Future<void> _approvePhoneRequest(dynamic req) async {
    final reqId = req['id'] ?? req['Id'];
    try {
      await widget.apiClient.dio.post('/specialist-phone-requests/$reqId/approve');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Հայտը հաջողությամբ հաստատվեց: Հեռախոսահամարները թարմացվեցին:'),
            backgroundColor: AdminTheme.successColor,
          ),
        );
        _fetchPhoneRequests();
        _fetchSpecialists();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Հաստատման սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _rejectPhoneRequest(dynamic req) async {
    final noteHyController = TextEditingController();
    final noteEnController = TextEditingController();
    final noteRuController = TextEditingController();
    final reqId = req['id'] ?? req['Id'];
    final specName = req['specialistName'] ?? req['SpecialistName'] ?? 'Մասնագետ';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AdminTheme.borderColor)),
        title: Text('Մերժել հայտը - $specName', style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminTheme.warningColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AdminTheme.warningColor),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AdminTheme.warningColor, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '⚠️ Անպայման կապվեք տվյալ մասնագետի հետ, բացատրեք, թե ինչու եք մերժել:',
                        style: TextStyle(fontSize: 12, color: AdminTheme.textPrimary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteHyController,
                decoration: const InputDecoration(
                  labelText: 'Մերժման պատճառ (Հայերեն) *',
                  hintText: 'Մուտքագրեք մերժման պատճառը հայերեն...',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteEnController,
                decoration: const InputDecoration(
                  labelText: 'Մերժման պատճառ (Անգլերեն)',
                  hintText: 'Rejection reason in English...',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteRuController,
                decoration: const InputDecoration(
                  labelText: 'Մերժման պատճառ (Ռուսերեն)',
                  hintText: 'Причина отклонения на русском...',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.errorColor),
                onPressed: () async {
                  final reasonHy = noteHyController.text.trim();
                  final reasonEn = noteEnController.text.trim();
                  final reasonRu = noteRuController.text.trim();
                  if (reasonHy.isEmpty && reasonEn.isEmpty && reasonRu.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Մերժման պատճառը մուտքագրելը պարտադիր է առնվազն մեկ լեզվով:'),
                        backgroundColor: AdminTheme.errorColor,
                      ),
                    );
                    return;
                  }
                  Navigator.pop(ctx);
                  try {
                    await widget.apiClient.dio.post(
                      '/specialist-phone-requests/$reqId/reject',
                      data: {
                        'noteHy': reasonHy,
                        'noteEn': reasonEn,
                        'noteRu': reasonRu,
                        'note': reasonHy.isNotEmpty ? reasonHy : (reasonEn.isNotEmpty ? reasonEn : reasonRu),
                      },
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Հայտը մերժվեց: Պատճառն ուղարկվեց մասնագետին:'),
                          backgroundColor: AdminTheme.warningColor,
                        ),
                      );
                      _fetchPhoneRequests();
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Մերժման սխալ․ ${ErrorFormatter.format(e)}'),
                          backgroundColor: AdminTheme.errorColor,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Մերժել Հայտը', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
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

  void _showChangePasswordDialog(SpecialistModel specialist) {
    final passwordController = TextEditingController();
    bool isObscured = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Փոխել գաղտնաբառը - ${specialist.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Մուտքագրեք նոր գաղտնաբառը (նվազագույնը 6 նիշ)․'),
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
                  try {
                    await widget.apiClient.dio.post(
                      '/specialists/${specialist.id}/password',
                      data: {'newPassword': newPass},
                    );
                  } catch (e) {
                    if (e is DioException && e.response?.statusCode == 404) {
                      bool success = false;
                      try {
                        final usersRes = await widget.apiClient.dio.get('/users');
                        if (usersRes.data is List) {
                          final spPhoneClean = specialist.phone.replaceAll(RegExp(r'\D'), '');
                          final spEmailClean = (specialist.email ?? '').trim().toLowerCase();

                          dynamic matchingUser;
                          for (final u in (usersRes.data as List)) {
                            final uPhoneClean = (u['phone'] ?? '').toString().replaceAll(RegExp(r'\D'), '');
                            final uEmailClean = (u['email'] ?? '').toString().trim().toLowerCase();
                            if ((spPhoneClean.isNotEmpty && uPhoneClean.isNotEmpty &&
                                 (uPhoneClean.endsWith(spPhoneClean) || spPhoneClean.endsWith(uPhoneClean))) ||
                                (spEmailClean.isNotEmpty && uEmailClean == spEmailClean)) {
                              matchingUser = u;
                              break;
                            }
                          }

                          if (matchingUser != null && matchingUser['id'] != null) {
                            await widget.apiClient.dio.post(
                              '/users/${matchingUser['id']}/password',
                              data: {'newPassword': newPass},
                            );
                            success = true;
                          }
                        }
                      } catch (_) {}

                      if (!success) {
                        try {
                          await widget.apiClient.dio.post(
                            '/auth/change-password',
                            data: {
                              'phone': specialist.phone,
                              'newPassword': newPass,
                            },
                          );
                          success = true;
                        } catch (_) {}
                      }

                      if (!success) {
                        rethrow;
                      }
                    } else {
                      rethrow;
                    }
                  }

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Գաղտնաբառը հաջողությամբ փոխվեց ${specialist.name}-ի համար'),
                        backgroundColor: AdminTheme.successColor,
                      ),
                    );
                    _fetchSpecialists();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Գաղտնաբառի փոփոխման սխալ․ ${ErrorFormatter.format(e)}'),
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

  Future<void> _showSpecialistModal({SpecialistModel? specialist}) async {
    if (_dbCategories.isEmpty) {
      await _fetchDbCategories();
    }

    final isEditing = specialist != null;

    // 1. Trilingual Name Controllers
    final nameHyController = TextEditingController(text: specialist?.nameHy ?? specialist?.name ?? '');
    final nameEnController = TextEditingController(text: specialist?.nameEn ?? '');
    final nameRuController = TextEditingController(text: specialist?.nameRu ?? '');

    // 2. Trilingual JobTitle Controllers
    final jobTitleHyController = TextEditingController(text: specialist?.jobTitleHy ?? specialist?.jobTitle ?? '');
    final jobTitleEnController = TextEditingController(text: specialist?.jobTitleEn ?? '');
    final jobTitleRuController = TextEditingController(text: specialist?.jobTitleRu ?? '');

    // 3. Trilingual Bio Controllers
    final bioHyController = TextEditingController(text: specialist?.bioHy ?? specialist?.bio ?? '');
    final bioEnController = TextEditingController(text: specialist?.bioEn ?? '');
    final bioRuController = TextEditingController(text: specialist?.bioRu ?? '');

    final phoneController = TextEditingController(text: specialist?.phone ?? '');
    final List<TextEditingController> additionalPhoneControllers = (specialist?.additionalPhones ?? [])
        .map((p) => TextEditingController(text: p))
        .toList();
    final emailController = TextEditingController(text: specialist?.email ?? '');
    final experienceYearsController = TextEditingController(text: specialist != null ? '${specialist.experienceYears}' : '3');
    final workingHoursController = TextEditingController(text: specialist?.workingHours ?? '10:00 - 19:00 (Երկ-Ուրբ)');
    final commissionRateController = TextEditingController(text: specialist != null ? '${specialist.commissionRate}' : '50');

    final existingName = specialist?.salonName ?? '';
    final existingId = specialist?.salonId;

    bool isFreelancerSelected = existingName.contains('Անկախ') || existingName.contains('Freelancer') || existingName.isEmpty || (existingId == null && specialist == null);

    final Set<String> selectedSalonIds = {};
    if (existingId != null && existingId.isNotEmpty) {
      selectedSalonIds.add(existingId);
    }
    for (final s in _salons) {
      if (existingName.toLowerCase().contains(s.name.toLowerCase())) {
        selectedSalonIds.add(s.id);
      }
    }

    final Map<String, TextEditingController> workplaceHoursControllers = {};
    if (specialist != null && specialist.workplacesJson.isNotEmpty && specialist.workplacesJson != '[]') {
      try {
        final List parsed = jsonDecode(specialist.workplacesJson);
        for (final item in parsed) {
          final sId = item['salonId']?.toString();
          final sName = item['salonName']?.toString() ?? '';
          final wHours = item['workingHours']?.toString() ?? specialist.workingHours ?? '10:00 - 19:00 (Երկ-Ուրբ)';
          if (sId == null || sName.contains('Անկախ')) {
            isFreelancerSelected = true;
            workplaceHoursControllers['freelancer'] = TextEditingController(text: wHours);
          } else {
            selectedSalonIds.add(sId);
            workplaceHoursControllers[sId] = TextEditingController(text: wHours);
          }
        }
      } catch (_) {}
    }

    if (isFreelancerSelected && !workplaceHoursControllers.containsKey('freelancer')) {
      workplaceHoursControllers['freelancer'] = TextEditingController(text: specialist?.workingHours ?? '10:00 - 19:00 (Երկ-Ուրբ)');
    }
    for (final sId in selectedSalonIds) {
      if (!workplaceHoursControllers.containsKey(sId)) {
        workplaceHoursControllers[sId] = TextEditingController(text: specialist?.workingHours ?? '10:00 - 19:00 (Երկ-Ուրբ)');
      }
    }

    String? selectedSalonId = existingId;
    String? selectedSalonName = existingName.isNotEmpty ? existingName : 'Անկախ մասնագետ';
    String? avatarBase64OrUrl = specialist?.avatarUrl;

    String activeLang = 'hy';
    bool isTranslating = false;

    final categories = _dbCategories.isNotEmpty
        ? _dbCategories.map((c) => (c['nameHy'] ?? c['name'] ?? '').toString()).where((s) => s.isNotEmpty).toList()
        : [
            'Վարսավիր',
            'Մատնահարդար',
            'Գեղեցկություն',
            'Barber Shop',
            'Սպա / Մասաժ',
            'Կոսմետոլոգիա',
          ];

    String selectedCategory = (specialist != null && specialist.category.isNotEmpty) ? specialist.category : categories.first;

    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          TextEditingController activeNameController;
          TextEditingController activeBioController;
          String langHintSuffix = '';

          if (activeLang == 'en') {
            activeNameController = nameEnController;
            activeBioController = bioEnController;
            langHintSuffix = '(🇬🇧 English)';
          } else if (activeLang == 'ru') {
            activeNameController = nameRuController;
            activeBioController = bioRuController;
            langHintSuffix = '(🇷🇺 Русский)';
          } else {
            activeNameController = nameHyController;
            activeBioController = bioHyController;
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
              width: 860,
              constraints: const BoxConstraints(maxWidth: 880, maxHeight: 840),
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
                  // Header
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
                          child: const Icon(Icons.badge_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Խմբագրել Մասնագետի Պրոֆիլը' : 'Գրանցել Նոր Մասնագետ (Fresha Team Onboarding)',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Լրացրեք մասնագետի եռալեզու (🇦🇲/🇬🇧/🇷🇺) պաշտոնական տվյալները',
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
                                          final jobMap = {'hy': jobTitleHyController, 'en': jobTitleEnController, 'ru': jobTitleRuController};
                                          final bioMap = {'hy': bioHyController, 'en': bioEnController, 'ru': bioRuController};

                                          for (var target in targetLangs) {
                                            if (nameMap[activeLang]!.text.trim().isNotEmpty) {
                                              nameMap[target]!.text = await TranslationService.translate(
                                                nameMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                            if (jobMap[activeLang]!.text.trim().isNotEmpty) {
                                              jobMap[target]!.text = await TranslationService.translate(
                                                jobMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                            if (bioMap[activeLang]!.text.trim().isNotEmpty) {
                                              bioMap[target]!.text = await TranslationService.translate(
                                                bioMap[activeLang]!.text,
                                                targetLang: target,
                                                sourceLang: activeLang,
                                              );
                                            }
                                          }

                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('✨ Բոլոր դաշտերը (Անուն, Պաշտոն, Bio) ավտո-թարգմանվեցին!'),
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

                          // CATEGORY SELECTOR CHIPS
                          const Text(
                            'ՄԱՍՆԱԳԻՏԱՑՈՒՄԸ (CATEGORY)',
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
                              // Left Column: Personal & Contact
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ԱՆՁՆԱԿԱՆ ՏՎՅԱԼՆԵՐ $langHintSuffix',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: activeNameController,
                                      decoration: InputDecoration(
                                        labelText: 'Անուն Ազգանուն $langHintSuffix *',
                                        hintText: 'օր․ Անի Սարգսյան',
                                        prefixIcon: const Icon(Icons.person_outline),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: phoneController,
                                      keyboardType: TextInputType.phone,
                                      decoration: InputDecoration(
                                        labelText: 'Հիմնական հեռախոսահամար *',
                                        hintText: '+374 99 123456',
                                        prefixIcon: const Icon(Icons.phone_outlined),
                                        suffixIcon: IconButton(
                                          icon: const Icon(Icons.add_circle_outline_rounded, color: AdminTheme.accentColor),
                                          tooltip: 'Ավելացնել լրացուցիչ համար',
                                          onPressed: () {
                                            setModalState(() {
                                              additionalPhoneControllers.add(TextEditingController());
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    for (int i = 0; i < additionalPhoneControllers.length; i++) ...[
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: additionalPhoneControllers[i],
                                              keyboardType: TextInputType.phone,
                                              decoration: InputDecoration(
                                                labelText: 'Լրացուցիչ համար ${i + 1}',
                                                hintText: '+374 99 654321',
                                                prefixIcon: const Icon(Icons.phone_paused_outlined),
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, color: AdminTheme.errorColor),
                                            tooltip: 'Ջնջել համարը',
                                            onPressed: () {
                                              setModalState(() {
                                                additionalPhoneControllers.removeAt(i);
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          setModalState(() {
                                            additionalPhoneControllers.add(TextEditingController());
                                          });
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AdminTheme.accentColor,
                                          side: const BorderSide(color: AdminTheme.accentColor),
                                        ),
                                        icon: const Icon(Icons.add_rounded, size: 18),
                                        label: const Text('+ Ավելացնել լրացուցիչ համար'),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: const InputDecoration(
                                        labelText: 'Էլ․ փոստ (Email)',
                                        hintText: 'example@gmail.com',
                                        prefixIcon: Icon(Icons.email_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: experienceYearsController,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Փորձառություն (տարիներ)',
                                        hintText: '3',
                                        prefixIcon: Icon(Icons.history_edu_outlined),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: commissionRateController,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Միջնորդավճար / Commission (%)',
                                        hintText: '50',
                                        prefixIcon: Icon(Icons.percent_outlined),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 20),

                              // Right Column: Salon Assignment & Work Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'ՍՐԱՀ ԵՎ ԱՇԽԱՏԱՆՔԱՅԻՆ ՊԱՅՄԱՆՆԵՐ',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                                    ),
                                    const SizedBox(height: 12),
                                    Builder(
                                      builder: (context) {
                                        void updateSelectedSalons() {
                                          final names = <String>[];
                                          if (isFreelancerSelected) {
                                            names.add('Անկախ մասնագետ');
                                          }
                                          for (final s in _salons) {
                                            if (selectedSalonIds.contains(s.id)) {
                                              names.add(s.name);
                                            }
                                          }
                                          selectedSalonName = names.isNotEmpty ? names.join(', ') : 'Անկախ մասնագետ';
                                          selectedSalonId = selectedSalonIds.isNotEmpty ? selectedSalonIds.first : null;
                                        }

                                        return PopupMenuButton<void>(
                                          tooltip: 'Ընտրել սրահները',
                                          offset: const Offset(0, 52),
                                          color: AdminTheme.cardBg,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(16),
                                            side: const BorderSide(color: AdminTheme.borderColor),
                                          ),
                                          itemBuilder: (menuCtx) {
                                            return [
                                              PopupMenuItem<void>(
                                                enabled: false,
                                                child: StatefulBuilder(
                                                  builder: (ctx, setMenuState) {
                                                    return InkWell(
                                                      onTap: () {
                                                        setModalState(() {
                                                          isFreelancerSelected = !isFreelancerSelected;
                                                          updateSelectedSalons();
                                                        });
                                                        setMenuState(() {});
                                                      },
                                                      child: Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                                        child: Row(
                                                          children: [
                                                            Checkbox(
                                                              value: isFreelancerSelected,
                                                              activeColor: AdminTheme.accentColor,
                                                              onChanged: (val) {
                                                                setModalState(() {
                                                                  isFreelancerSelected = val ?? false;
                                                                  updateSelectedSalons();
                                                                });
                                                                setMenuState(() {});
                                                              },
                                                            ),
                                                            const Icon(Icons.person_outline_rounded, size: 18, color: AdminTheme.accentColor),
                                                            const SizedBox(width: 8),
                                                            const Expanded(
                                                              child: Text(
                                                                'Անկախ մասնագետ (Freelancer)',
                                                                style: TextStyle(color: AdminTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              const PopupMenuDivider(),
                                              ..._salons.map((s) {
                                                return PopupMenuItem<void>(
                                                  enabled: false,
                                                  child: StatefulBuilder(
                                                    builder: (ctx, setMenuState) {
                                                      final isSelected = selectedSalonIds.contains(s.id);
                                                      return InkWell(
                                                        onTap: () {
                                                          setModalState(() {
                                                            if (isSelected) {
                                                              selectedSalonIds.remove(s.id);
                                                            } else {
                                                              selectedSalonIds.add(s.id);
                                                            }
                                                            updateSelectedSalons();
                                                          });
                                                          setMenuState(() {});
                                                        },
                                                        child: Padding(
                                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                                          child: Row(
                                                            children: [
                                                              Checkbox(
                                                                value: isSelected,
                                                                activeColor: AdminTheme.accentColor,
                                                                onChanged: (val) {
                                                                  setModalState(() {
                                                                    if (val == true) {
                                                                      selectedSalonIds.add(s.id);
                                                                    } else {
                                                                      selectedSalonIds.remove(s.id);
                                                                    }
                                                                    updateSelectedSalons();
                                                                  });
                                                                  setMenuState(() {});
                                                                },
                                                              ),
                                                              const Icon(Icons.storefront_rounded, size: 18, color: AdminTheme.accentColor),
                                                              const SizedBox(width: 8),
                                                              Expanded(
                                                                child: Text(
                                                                  s.name,
                                                                  style: const TextStyle(color: AdminTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                );
                                              }),
                                            ];
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                            decoration: BoxDecoration(
                                              color: AdminTheme.darkBg,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: AdminTheme.borderColor),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.store_rounded, color: AdminTheme.accentColor, size: 20),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    selectedSalonName ?? 'Ընտրել Սրահը',
                                                    style: const TextStyle(color: AdminTheme.textPrimary, fontSize: 13),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const Icon(Icons.arrow_drop_down, color: AdminTheme.textSecondary),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    if (isFreelancerSelected) ...[
                                      TextField(
                                        controller: workplaceHoursControllers.putIfAbsent(
                                          'freelancer',
                                          () => TextEditingController(text: workingHoursController.text.isNotEmpty ? workingHoursController.text : '10:00 - 22:00 (Երկ-Ուրբ)'),
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Ժամեր՝ Անկախ մասնագետ (Freelancer)',
                                          hintText: 'օրինակ՝ 09:00 - 12:00',
                                          prefixIcon: Icon(Icons.person_outline_rounded),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    for (final sId in selectedSalonIds) ...[
                                      Builder(builder: (ctx) {
                                        final s = _salons.firstWhere(
                                          (salon) => salon.id == sId,
                                          orElse: () => SalonModel(id: sId, name: 'Սրահ', address: '', phone: '', rating: 0, reviewCount: 0, isBlocked: false),
                                        );
                                        final ctrl = workplaceHoursControllers.putIfAbsent(
                                          sId,
                                          () => TextEditingController(text: workingHoursController.text.isNotEmpty ? workingHoursController.text : '10:00 - 22:00 (Երկ-Ուրբ)'),
                                        );
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 10.0),
                                          child: TextField(
                                            controller: ctrl,
                                            decoration: InputDecoration(
                                              labelText: 'Ժամեր՝ ${s.name}',
                                              hintText: 'օրինակ՝ 13:00 - 15:00',
                                              prefixIcon: const Icon(Icons.storefront_rounded),
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                    const SizedBox(height: 14),

                                    // Base64 Avatar File Upload Button
                                    InkWell(
                                      onTap: () async {
                                        final base64Image = await ImagePickerHelper.pickImageAsBase64();
                                        if (base64Image != null) {
                                          setModalState(() {
                                            avatarBase64OrUrl = base64Image;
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
                                            const Icon(Icons.account_box_outlined, color: AdminTheme.accentColor, size: 22),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    avatarBase64OrUrl != null && avatarBase64OrUrl!.isNotEmpty
                                                        ? 'Նկարը ընտրված է'
                                                        : 'Վերբեռնել Մասնագետի Նկարը (Avatar)',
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

                          const SizedBox(height: 16),

                          // Live Base64 / Network Avatar Preview Box
                          if (avatarBase64OrUrl != null && avatarBase64OrUrl!.trim().isNotEmpty)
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
                                    borderRadius: BorderRadius.circular(24),
                                    child: avatarBase64OrUrl!.startsWith('data:image/')
                                        ? Image.memory(
                                            base64Decode(avatarBase64OrUrl!.split(',').last),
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
                                            _fixImageUrl(avatarBase64OrUrl!),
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
                                        Text('Ավատարի նախադիտում (Base64 Avatar Ready)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                                        Text('Նկարը պատրաստ է սերվերում պահվելու', style: TextStyle(fontSize: 11, color: AdminTheme.successColor)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: AdminTheme.errorColor),
                                    onPressed: () {
                                      setModalState(() {
                                        avatarBase64OrUrl = null;
                                      });
                                    },
                                    tooltip: 'Ջնջել նկարը',
                                  ),
                                ],
                              ),
                            ),

                          const SizedBox(height: 16),

                          // BIO & EXPERIENCE DESCRIPTION
                          Text(
                            'ԻՆՔՆԱԿԵՆՍԱԳՐԱԿԱՆ ԵՎ ՓՈՐՁԻ ՆԿԱՐԱԳՐՈՒԹՅՈՒՆ (BIO) $langHintSuffix',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.textSecondary, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: activeBioController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Նկարագրություն / Bio $langHintSuffix',
                              hintText: 'Նկարագրեք մասնագետի աշխատանքային փորձը, մասնագիտական հմտությունները...',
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

                                    final primaryJobTitle = jobTitleHyController.text.trim().isNotEmpty
                                        ? jobTitleHyController.text.trim()
                                        : (jobTitleEnController.text.trim().isNotEmpty
                                            ? jobTitleEnController.text.trim()
                                            : jobTitleRuController.text.trim());

                                    if (primaryName.isEmpty || phoneController.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Խնդրում ենք լրացնել պարտադիր դաշտերը (Անուն, Հեռախոս)'),
                                          backgroundColor: AdminTheme.warningColor,
                                        ),
                                      );
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                    });

                                    final List<Map<String, dynamic>> workplacesList = [];
                                    if (isFreelancerSelected) {
                                      final h = workplaceHoursControllers['freelancer']?.text.trim() ?? workingHoursController.text.trim();
                                      workplacesList.add({
                                        'salonId': null,
                                        'salonName': 'Անկախ մասնագետ',
                                        'workingHours': h.isNotEmpty ? h : '10:00 - 19:00 (Երկ-Ուրբ)',
                                      });
                                    }
                                    for (final sId in selectedSalonIds) {
                                      final salon = _salons.firstWhere((s) => s.id == sId, orElse: () => SalonModel(
                                        id: sId,
                                        name: 'Սրահ',
                                        address: '',
                                        phone: '',
                                        rating: 0.0,
                                        reviewCount: 0,
                                        isBlocked: false,
                                      ));
                                      final h = workplaceHoursControllers[sId]?.text.trim() ?? workingHoursController.text.trim();
                                      workplacesList.add({
                                        'salonId': sId,
                                        'salonName': salon.name,
                                        'workingHours': h.isNotEmpty ? h : '10:00 - 19:00 (Երկ-Ուրբ)',
                                      });
                                    }
                                    final workplacesJsonStr = jsonEncode(workplacesList);
                                    final combinedWorkingHours = workplacesList.map((w) => '${w['salonName']}: ${w['workingHours']}').join(' | ');

                                    final additionalPhonesList = additionalPhoneControllers
                                        .map((c) => c.text.trim())
                                        .where((t) => t.isNotEmpty)
                                        .toList();

                                    final data = {
                                      'name': primaryName,
                                      'nameHy': nameHyController.text.trim().isNotEmpty ? nameHyController.text.trim() : primaryName,
                                      'nameEn': nameEnController.text.trim().isNotEmpty ? nameEnController.text.trim() : primaryName,
                                      'nameRu': nameRuController.text.trim().isNotEmpty ? nameRuController.text.trim() : primaryName,
                                      'jobTitle': primaryJobTitle.isNotEmpty ? primaryJobTitle : null,
                                      'jobTitleHy': jobTitleHyController.text.trim().isNotEmpty ? jobTitleHyController.text.trim() : (primaryJobTitle.isNotEmpty ? primaryJobTitle : null),
                                      'jobTitleEn': jobTitleEnController.text.trim().isNotEmpty ? jobTitleEnController.text.trim() : (primaryJobTitle.isNotEmpty ? primaryJobTitle : null),
                                      'jobTitleRu': jobTitleRuController.text.trim().isNotEmpty ? jobTitleRuController.text.trim() : (primaryJobTitle.isNotEmpty ? primaryJobTitle : null),
                                      'category': selectedCategory,
                                      'phone': phoneController.text.trim(),
                                      'additionalPhones': additionalPhonesList,
                                      'additionalPhonesJson': jsonEncode(additionalPhonesList),
                                      'email': emailController.text.trim().isNotEmpty ? emailController.text.trim() : null,
                                      'salonId': selectedSalonId,
                                      'salonName': selectedSalonName,
                                      'workplacesJson': workplacesJsonStr,
                                      'avatarUrl': avatarBase64OrUrl != null && avatarBase64OrUrl!.trim().isNotEmpty ? avatarBase64OrUrl : null,
                                      'bio': bioHyController.text.trim().isNotEmpty ? bioHyController.text.trim() : (bioEnController.text.trim().isNotEmpty ? bioEnController.text.trim() : bioRuController.text.trim()),
                                      'bioHy': bioHyController.text.trim().isNotEmpty ? bioHyController.text.trim() : null,
                                      'bioEn': bioEnController.text.trim().isNotEmpty ? bioEnController.text.trim() : null,
                                      'bioRu': bioRuController.text.trim().isNotEmpty ? bioRuController.text.trim() : null,
                                      'experienceYears': int.tryParse(experienceYearsController.text.trim()) ?? 0,
                                      'workingHours': combinedWorkingHours.isNotEmpty ? combinedWorkingHours : (workingHoursController.text.trim().isNotEmpty ? workingHoursController.text.trim() : null),
                                      'commissionRate': double.tryParse(commissionRateController.text.trim()) ?? 0.0,
                                    };

                                    try {
                                      if (isEditing) {
                                        await widget.apiClient.dio.put('/specialists/${specialist.id}', data: data);
                                      } else {
                                        await widget.apiClient.dio.post('/specialists', data: data);
                                      }

                                      if (mounted) {
                                        Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(isEditing ? 'Մասնագետի պրոֆիլը թարմացվեց' : 'Նոր մասնագետը հաջողությամբ գրանցվեց'),
                                            backgroundColor: AdminTheme.successColor,
                                          ),
                                        );
                                        _fetchSpecialists();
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
                                      Icon(isEditing ? Icons.save_rounded : Icons.person_add_alt_1_rounded, color: Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        isEditing ? 'ՊԱՀՊԱՆԵԼ' : 'ԳՐԱՆՑԵԼ ՄԱՍՆԱԳԵՏԻՆ',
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

  void _showSpecialistDetailsDialog(SpecialistModel specialist) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AdminTheme.accentColor.withValues(alpha: 0.2),
              backgroundImage: _fixImageUrl(specialist.avatarUrl).isNotEmpty ? NetworkImage(_fixImageUrl(specialist.avatarUrl)) : null,
              child: specialist.avatarUrl == null || specialist.avatarUrl!.isEmpty
                  ? Text(specialist.name.isNotEmpty ? specialist.name[0].toUpperCase() : 'S', style: const TextStyle(color: AdminTheme.accentColor, fontWeight: FontWeight.bold))
                  : null,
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
              _detailRow('Անուն Ազգանուն', specialist.name),
              _detailRow('Պաշտոն / Job Title', specialist.jobTitle ?? '—'),
              _detailRow('Մասնագիտություն', specialist.category),
              _detailRow('Հեռախոս', ([specialist.phone, ...specialist.additionalPhones]).where((p) => p.trim().isNotEmpty).join(', ')),
              _detailRow('Էլ․ փոստ', specialist.email ?? '—'),
              _detailRow('Կցված Սրահը', specialist.salonName ?? 'Անկախ մասնագետ'),
              _detailRow('Աշխատանքային փորձ', '${specialist.experienceYears} տարի'),
              _detailRow('Աշխատանքային ժամեր', specialist.workingHours ?? '—'),
              _detailRow('Տոկոսադրույք', '${specialist.commissionRate}%'),
              _detailRow('Նկարագրություն / Bio', specialist.bio ?? '—'),
              _detailRow('Վարկանիշ', '${specialist.rating} (${specialist.reviewCount} կարծիք)'),
              _detailRow('Կարգավիճակ', specialist.isBlocked ? 'Արգելափակված (Թաքցված)' : specialist.isActivated ? 'Ակտիվ (Երևում է)' : 'Սպասում (Չակտիվացված)'),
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
            width: 140,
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
          sp.phone.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (sp.salonName != null && sp.salonName!.toLowerCase().contains(_searchQuery.toLowerCase()));
      if (_statusFilter == 'Active') {
        return matchesQuery && !sp.isBlocked;
      } else if (_statusFilter == 'Blocked') {
        return matchesQuery && sp.isBlocked;
      }
      return matchesQuery;
    }).toList();
  }

  Widget _buildStatusFilterToggle() {
    final pendingCount = _phoneRequests.where((r) => r['status'] == 'Pending' || r['Status'] == 'Pending').length;
    final options = [
      {'value': 'All', 'label': 'Բոլորը'},
      {'value': 'Active', 'label': 'Ակտիվ'},
      {'value': 'Blocked', 'label': 'Արգելափակված'},
      {'value': 'Requests', 'label': '📱 Հեռախոսի հայտեր${pendingCount > 0 ? " ($pendingCount)" : ""}'},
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
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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

  Widget _buildPhoneRequestsWidget() {
    final pendingRequests = _phoneRequests.where((r) => r['status'] == 'Pending' || r['Status'] == 'Pending').toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.phone_android_rounded, color: AdminTheme.warningColor, size: 24),
            const SizedBox(width: 10),
            const Text(
              '📱 Հեռախոսահամարների փոփոխման հայտեր',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AdminTheme.warningColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${pendingRequests.length}',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AdminTheme.accentColor, size: 22),
              onPressed: _fetchPhoneRequests,
              tooltip: 'Թարմացնել հայտերը',
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (pendingRequests.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(
              color: AdminTheme.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminTheme.borderColor),
            ),
            child: const Column(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: AdminTheme.successColor, size: 48),
                SizedBox(height: 12),
                Text('Այս պահին չկան սպասվող հայտեր', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 15, fontWeight: FontWeight.w500)),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pendingRequests.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final req = pendingRequests[index];
              final specName = req['specialistName'] ?? req['SpecialistName'] ?? 'Մասնագետ';
              final oldPhone = req['oldPrimaryPhone'] ?? req['OldPrimaryPhone'] ?? '—';
              final newPhone = req['newPrimaryPhone'] ?? req['NewPrimaryPhone'] ?? '—';
              final oldAddJson = req['oldAdditionalPhonesJson'] ?? req['OldAdditionalPhonesJson'] ?? '[]';
              final newAddJson = req['newAdditionalPhonesJson'] ?? req['NewAdditionalPhonesJson'] ?? '[]';

              List<String> parseAddPhones(String jsonStr) {
                try {
                  if (jsonStr.isEmpty || jsonStr == '[]') return [];
                  final List p = jsonDecode(jsonStr);
                  return p.map((e) => e.toString()).toList();
                } catch (_) {
                  return [];
                }
              }

              final oldAddList = parseAddPhones(oldAddJson.toString());
              final newAddList = parseAddPhones(newAddJson.toString());

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdminTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, color: AdminTheme.accentColor, size: 20),
                        const SizedBox(width: 8),
                        Text(specName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () => _approvePhoneRequest(req),
                          icon: const Icon(Icons.check_circle_outline, size: 16, color: Colors.white),
                          label: const Text('ՀԱՍՏԱՏԵԼ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminTheme.successColor,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => _rejectPhoneRequest(req),
                          icon: const Icon(Icons.cancel_outlined, size: 16, color: AdminTheme.errorColor),
                          label: const Text('ՄԵՐԺԵԼ', style: TextStyle(color: AdminTheme.errorColor, fontWeight: FontWeight.bold, fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AdminTheme.errorColor),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(color: AdminTheme.borderColor),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Box: Old Data (ՆԱԽԿԻՆ ՏՎՅԱԼՆԵՐ)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AdminTheme.errorColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AdminTheme.errorColor.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('🔴 ՆԱԽԿԻՆ ՏՎՅԱԼՆԵՐ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.errorColor, letterSpacing: 0.5)),
                                const SizedBox(height: 8),
                                Text('• Հիմնական՝ $oldPhone', style: const TextStyle(fontSize: 13, color: AdminTheme.textPrimary, decoration: TextDecoration.lineThrough)),
                                const SizedBox(height: 4),
                                Text(
                                  oldAddList.isNotEmpty ? '• Լրացուցիչ՝ ${oldAddList.join(", ")}' : '• Լրացուցիչ՝ (չկա)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminTheme.textSecondary,
                                    decoration: oldAddList.isNotEmpty ? TextDecoration.lineThrough : TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                          child: Icon(Icons.arrow_forward_rounded, color: AdminTheme.accentColor, size: 24),
                        ),
                        // Right Box: New Data (ՆՈՐ ՏՎՅԱԼՆԵՐ)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AdminTheme.successColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AdminTheme.successColor.withValues(alpha: 0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('🟢 ՆՈՐ ՏՎՅԱԼՆԵՐ (ՊԱՀԱՆՋՎՈՂ)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.successColor, letterSpacing: 0.5)),
                                const SizedBox(height: 8),
                                Text('• Հիմնական՝ $newPhone', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                                const SizedBox(height: 4),
                                Text(
                                  newAddList.isNotEmpty ? '• Լրացուցիչ՝ ${newAddList.join(", ")}' : '• Լրացուցիչ՝ (չկա)',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AdminTheme.successColor),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  // ─── ADMIN SOCIAL LINKS DIALOG ─────────────────────────────────────────────

  Future<void> _showAdminSocialLinksDialog(SpecialistModel specialist) async {
    List<SocialLinkModel> links = [];

    // Load existing links
    try {
      final res = await widget.apiClient.dio.get('/specialists/${specialist.id}/social-links');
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
                              Text(specialist.name, style: const TextStyle(fontSize: 12, color: AdminTheme.textSecondary)),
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
                                            await widget.apiClient.dio.delete('/specialists/${specialist.id}/social-links/${link.id}');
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
                    child: _AdminAddSocialLinkWidget(
                      onAdd: (url, platform) async {
                        try {
                          final res = await widget.apiClient.dio.post(
                            '/specialists/${specialist.id}/social-links',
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

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSpecialists;
    final pendingRequests = _phoneRequests.where((r) => r['status'] == 'Pending' || r['Status'] == 'Pending').toList();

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
                icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
                label: const Text('ԳՐԱՆՑԵԼ ՆՈՐ ՄԱՍՆԱԳԵՏ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.refresh, color: AdminTheme.accentColor),
                onPressed: () {
                  _fetchSpecialists();
                  _fetchPhoneRequests();
                },
                tooltip: 'Թարմացնել ցուցակը',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filter
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_statusFilter != 'Requests')
                SizedBox(
                  width: 320,
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: const InputDecoration(
                      hintText: 'Որոնել ըստ անվան, մասնագիտության կամ սրահի...',
                      prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
                    ),
                  ),
                ),
              _buildStatusFilterToggle(),
            ],
          ),
          const SizedBox(height: 20),

          // Compact Banner prompt when pending requests exist and user is in another tab
          if (_statusFilter != 'Requests' && pendingRequests.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AdminTheme.warningColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminTheme.warningColor),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_android_rounded, color: AdminTheme.warningColor, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Առկա է հեռախոսահամարների փոփոխման ${pendingRequests.length} սպասվող հայտ:',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => setState(() => _statusFilter = 'Requests'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                    label: const Text('ԴԻՏԵԼ ՀԱՅՏԵՐԸ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.warningColor,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),

          // Content List / Tab View
          Expanded(
            child: _statusFilter == 'Requests'
                ? SingleChildScrollView(child: _buildPhoneRequestsWidget())
                : _isLoading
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
                                        ? AdminTheme.errorColor.withValues(alpha: 0.2)
                                        : AdminTheme.accentColor.withValues(alpha: 0.2),
                                    backgroundImage: _fixImageUrl(sp.avatarUrl).isNotEmpty ? NetworkImage(_fixImageUrl(sp.avatarUrl)) : null,
                                    child: sp.avatarUrl == null || sp.avatarUrl!.isEmpty
                                        ? Text(
                                            sp.name.isNotEmpty ? sp.name[0].toUpperCase() : 'S',
                                            style: TextStyle(
                                              color: sp.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                        : null,
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          sp.name,
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (sp.jobTitle != null && sp.jobTitle!.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AdminTheme.accentColor.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            sp.jobTitle!,
                                            style: const TextStyle(fontSize: 11, color: AdminTheme.accentColor, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(width: 8),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star, color: Colors.amber, size: 16),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${sp.rating}',
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '${sp.category} • ${sp.phone} • ${sp.salonName ?? "Անկախ մասնագետ"}',
                                    style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Status Badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: sp.isBlocked
                                              ? AdminTheme.errorColor.withValues(alpha: 0.2)
                                              : sp.isActivated
                                                  ? AdminTheme.successColor.withValues(alpha: 0.2)
                                                  : AdminTheme.warningColor.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          sp.isBlocked ? 'Արգելափակված' : sp.isActivated ? 'Ակտիվ' : 'Սպասում',
                                          style: TextStyle(
                                            color: sp.isBlocked
                                                ? AdminTheme.errorColor
                                                : sp.isActivated
                                                    ? AdminTheme.successColor
                                                    : AdminTheme.warningColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      // View Info
                                      IconButton(
                                        icon: const Icon(Icons.info_outline, color: AdminTheme.textSecondary, size: 18),
                                        onPressed: () => _showSpecialistDetailsDialog(sp),
                                        tooltip: 'Տեսնել տվյալները',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                      ),
                                      // Manage Specialist Services
                                      IconButton(
                                        icon: const Icon(Icons.design_services_rounded, color: Color(0xFF965EFF), size: 18),
                                        onPressed: () => _showSpecialistServicesManagerDialog(sp),
                                        tooltip: 'Ծառայություններ',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                      ),
                                      // Manage Social Links
                                      IconButton(
                                        icon: const Icon(Icons.share_rounded, color: Color(0xFF29A9EA), size: 18),
                                        onPressed: () => _showAdminSocialLinksDialog(sp),
                                        tooltip: 'Սոց. հղումներ',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                      ),
                                      // Edit Specialist
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor, size: 18),
                                        onPressed: () => _showSpecialistModal(specialist: sp),
                                        tooltip: 'Խմբագրել',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                      ),
                                      // Change Password Button
                                      IconButton(
                                        icon: const Icon(Icons.key_outlined, color: AdminTheme.warningColor, size: 18),
                                        onPressed: () => _showChangePasswordDialog(sp),
                                        tooltip: 'Փոխել գաղտնաբառը',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                      ),
                                      // Block / Unblock Toggle
                                      IconButton(
                                        icon: Icon(
                                          sp.isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                                          color: sp.isBlocked ? AdminTheme.successColor : AdminTheme.errorColor,
                                          size: 18,
                                        ),
                                        onPressed: () => _toggleBlock(sp),
                                        tooltip: sp.isBlocked ? 'Արգելաբացել' : 'Արգելափակել',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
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

  String _transliterateToEn(String input) {
    const map = {
      'ա': 'a', 'բ': 'b', 'գ': 'g', 'դ': 'd', 'ե': 'e', 'զ': 'z', 'է': 'e', 'ը': 'y',
      'թ': 't', 'ժ': 'zh', 'ի': 'i', 'լ': 'l', 'խ': 'kh', 'ծ': 'ts', 'կ': 'k', 'հ': 'h',
      'ձ': 'dz', 'ղ': 'gh', 'ճ': 'ch', 'մ': 'm', 'յ': 'y', 'ն': 'n', 'շ': 'sh', 'ո': 'o',
      'չ': 'ch', 'պ': 'p', 'ջ': 'j', 'ռ': 'r', 'ս': 's', 'վ': 'v', 'տ': 't', 'ր': 'r',
      'ց': 'ts', 'ու': 'u', 'փ': 'p', 'ք': 'k', 'և': 'ev', 'օ': 'o', 'ֆ': 'f',
      'Ա': 'A', 'Բ': 'B', 'Գ': 'G', 'Դ': 'D', 'Ե': 'E', 'Զ': 'Z', 'Է': 'E', 'Ը': 'Y',
      'Թ': 'T', 'Ժ': 'Zh', 'Ի': 'I', 'Լ': 'L', 'Խ': 'Kh', 'Ծ': 'Ts', 'Կ': 'K', 'Հ': 'H',
      'Ձ': 'Dz', 'Ղ': 'Gh', 'Ճ': 'Ch', 'Մ': 'M', 'Յ': 'Y', 'Ն': 'N', 'Շ': 'Sh', 'Ո': 'O',
      'Չ': 'Ch', 'Պ': 'P', 'Ջ': 'J', 'Ռ': 'R', 'Ս': 'S', 'Վ': 'V', 'Տ': 'T', 'Ր': 'R',
      'Ց': 'Ts', 'ՈՒ': 'U', 'Փ': 'P', 'Ք': 'K', 'Օ': 'O', 'Ֆ': 'F',
    };
    String result = input;
    map.forEach((arm, lat) {
      result = result.replaceAll(arm, lat);
    });
    return result;
  }

  String _transliterateToRu(String input) {
    const map = {
      'ա': 'а', 'բ': 'б', 'գ': 'г', 'դ': 'д', 'ե': 'е', 'զ': 'з', 'է': 'э', 'ը': 'ы',
      'թ': 'т', 'ժ': 'ж', 'ի': 'и', 'լ': 'л', 'խ': 'х', 'ծ': 'ц', 'կ': 'к', 'հ': 'х',
      'ձ': 'дз', 'ղ': 'г', 'ճ': 'ч', 'մ': 'м', 'յ': 'й', 'ն': 'н', 'շ': 'ш', 'ո': 'о',
      'չ': 'ч', 'պ': 'п', 'ջ': 'дж', 'ռ': 'р', 'ս': 'с', 'վ': 'в', 'տ': 'т', 'ր': 'р',
      'ց': 'ц', 'ու': 'у', 'փ': 'п', 'ք': 'к', 'և': 'ев', 'օ': 'о', 'ֆ': 'ф',
      'Ա': 'А', 'Բ': 'Б', 'Գ': 'Г', 'Դ': 'Д', 'Ե': 'Е', 'Զ': 'З', 'Է': 'Э', 'Ը': 'Ы',
      'Թ': 'Т', 'Ժ': 'Ж', 'Ի': 'И', 'Լ': 'Л', 'Խ': 'Х', 'Ծ': 'Ц', 'Կ': 'К', 'Հ': 'Х',
      'Ձ': 'Дз', 'Ղ': 'Г', 'Ճ': 'Ч', 'Մ': 'М', 'Յ': 'Й', 'Ն': 'Н', 'Շ': 'Ш', 'Ո': 'О',
      'Չ': 'Ч', 'Պ': 'П', 'Ջ': 'Дж', 'Ռ': 'Р', 'Ս': 'С', 'Վ': 'В', 'Տ': 'Т', 'Ր': 'Р',
      'Ց': 'Ц', 'ՈՒ': 'У', 'Փ': 'П', 'Ք': 'К', 'Օ': 'О', 'Ֆ': 'Ф',
    };
    String result = input;
    map.forEach((arm, cyr) {
      result = result.replaceAll(arm, cyr);
    });
    return result;
  }

  Future<void> _saveServicesToBackendApi(dynamic sp, List<Map<String, dynamic>> servicesList) async {
    try {
      final payload = {
        'name': sp.name,
        'category': sp.category,
        'phone': sp.phone,
        'jobTitle': sp.jobTitle,
        'email': sp.email,
        'salonId': sp.salonId,
        'salonName': sp.salonName,
        'avatarUrl': sp.avatarUrl,
        'bio': sp.bio,
        'experienceYears': sp.experienceYears,
        'workingHours': sp.workingHours,
        'commissionRate': sp.commissionRate,
        'servicesJson': jsonEncode(servicesList),
        'workplacesJson': sp.workplacesJson,
      };

      await widget.apiClient.dio.put('/specialists/${sp.id}', data: payload);
      _fetchSpecialists();
    } catch (e) {
      print('Error saving specialist services to backend: $e');
    }
  }

  void _showAdminAddEditServiceModal(Map<String, dynamic>? service, Function(Map<String, dynamic>) onSave) {
    final titleHyCtrl = TextEditingController(text: service?['titleHy'] ?? '');
    final titleEnCtrl = TextEditingController(text: service?['titleEn'] ?? '');
    final titleRuCtrl = TextEditingController(text: service?['titleRu'] ?? '');
    final priceCtrl = TextEditingController(text: service?['price'] ?? '');
    final durationCtrl = TextEditingController(text: service?['duration'] ?? '');

    void autoTranslateServices(StateSetter dialogSetState) {
      final hy = titleHyCtrl.text.trim();
      final en = titleEnCtrl.text.trim();
      final ru = titleRuCtrl.text.trim();

      final sourceText = hy.isNotEmpty ? hy : (en.isNotEmpty ? en : ru);
      if (sourceText.isEmpty) return;

      final dict = {
        'ամրեցում': {'en': 'Nail Strengthening', 'ru': 'Укрепление ногтей'},
        'ամրացում': {'en': 'Nail Strengthening', 'ru': 'Укрепление ногтей'},
        'լիցք': {'en': 'Refill', 'ru': 'Коррекция'},
        'աճեցում': {'en': 'Extension', 'ru': 'Наращивание'},
        'ձևավորում': {'en': 'Shaping & Design', 'ru': 'Оформление и дизайн'},
        'մաքրում': {'en': 'Cleansing', 'ru': 'Чистка'},
        'վարսահարդարում': {'en': 'Haircut & Styling', 'ru': 'Стрижка и укладка'},
        'մատնահարդարում': {'en': 'Manicure', 'ru': 'Маникюр'},
        'պեդիկյուր': {'en': 'Pedicure', 'ru': 'Педикюр'},
        'մազերի ներկում': {'en': 'Hair Coloring', 'ru': 'Окрашивание волос'},
        'դիմահարդարում': {'en': 'Makeup', 'ru': 'Макияж'},
        'մասաժ': {'en': 'Massage', 'ru': 'Массаж'},
        'եղունգների աճեցում': {'en': 'Nail Extension', 'ru': 'Наращивание ногтей'},
        'մազահեռացում': {'en': 'Depilation', 'ru': 'Депиляция'},
        'լազերային էպիլյացիա': {'en': 'Laser Hair Removal', 'ru': 'Лазерная эпиляция'},
        'կոսմետոլոգիա': {'en': 'Cosmetology', 'ru': 'Косметология'},
        'պիլինգ': {'en': 'Peeling', 'ru': 'Пилинг'},
        'խնամք': {'en': 'Care Treatment', 'ru': 'Уход'},
        'հոնքեր': {'en': 'Eyebrows', 'ru': 'Брови'},
        'թարթիչներ': {'en': 'Eyelashes', 'ru': 'Ресницы'},
      };

      String key = sourceText.toLowerCase();
      String? matchedEn;
      String? matchedRu;

      for (var entry in dict.entries) {
        if (key.contains(entry.key)) {
          matchedEn = entry.value['en'];
          matchedRu = entry.value['ru'];
          break;
        }
      }

      String autoEn = matchedEn ?? _transliterateToEn(sourceText);
      String autoRu = matchedRu ?? _transliterateToRu(sourceText);

      dialogSetState(() {
        if (titleHyCtrl.text.isEmpty) titleHyCtrl.text = sourceText;
        titleEnCtrl.text = autoEn;
        titleRuCtrl.text = autoRu;
      });
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, dialogSetState) {
          return AlertDialog(
            backgroundColor: AdminTheme.cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    service == null ? 'Ավելացնել Նոր Ծառայություն' : 'Խմբագրել Ծառայությունը',
                    style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => autoTranslateServices(dialogSetState),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AdminTheme.accentColor),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.auto_awesome, size: 14, color: AdminTheme.accentColor),
                  label: const Text(
                    '⚡ Ավտո-Թարգմանել',
                    style: TextStyle(fontSize: 10, color: AdminTheme.accentColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleHyCtrl,
                    decoration: const InputDecoration(labelText: 'Անվանում (🇦🇲 Հայերեն) *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleEnCtrl,
                    decoration: const InputDecoration(labelText: 'Անվանում (🇬🇧 Անգլերեն)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleRuCtrl,
                    decoration: const InputDecoration(labelText: 'Անվանում (🇷🇺 Ռուսերեն)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    decoration: const InputDecoration(labelText: 'Գին (օր․ AMD 8,000) *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: durationCtrl,
                    decoration: const InputDecoration(labelText: 'Տևողություն (օր․ 60 min)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('ՉԵՂԱՐԿԵԼ', style: TextStyle(color: AdminTheme.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () {
                  autoTranslateServices(dialogSetState);

                  final hy = titleHyCtrl.text.trim();
                  final en = titleEnCtrl.text.trim();
                  final ru = titleRuCtrl.text.trim();
                  final price = priceCtrl.text.trim();
                  final duration = durationCtrl.text.trim();

                  if (hy.isEmpty && en.isEmpty) return;

                  onSave({
                    'titleHy': hy.isNotEmpty ? hy : en,
                    'titleEn': en.isNotEmpty ? en : hy,
                    'titleRu': ru.isNotEmpty ? ru : hy,
                    'price': price.isNotEmpty ? (price.startsWith('AMD') ? price : 'AMD $price') : 'AMD 5,000',
                    'duration': duration.isNotEmpty ? duration : '60 min',
                  });

                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.accentColor),
                child: const Text('ՊԱՀՊԱՆԵԼ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

    void _showSpecialistServicesManagerDialog(dynamic sp) {
    List<Map<String, dynamic>> services = [];
    if (sp.servicesJson != null && sp.servicesJson.toString().trim().isNotEmpty && sp.servicesJson.toString() != '[]') {
      try {
        services = List<Map<String, dynamic>>.from(jsonDecode(sp.servicesJson.toString()));
      } catch (_) {}
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: AdminTheme.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Container(
                width: 650,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF965EFF).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.design_services_rounded, color: Color(0xFF965EFF), size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ծառայությունների Կառավարում (${sp.name})',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Ավելացրեք, փոփոխեք կամ ջնջեք մասնագետի ծառայությունները',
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
                    const SizedBox(height: 16),
                    const Divider(color: AdminTheme.borderColor),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'ԱՌԿԱ ԾԱՌԱՅՈՒԹՅՈՒՆՆԵՐ (${services.length})',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AdminTheme.accentColor, letterSpacing: 0.8),
                        ),
                        ElevatedButton.icon(
                          onPressed: () {
                            _showAdminAddEditServiceModal(null, (newService) async {
                              setDialogState(() {
                                services.add(newService);
                              });
                              await _saveServicesToBackendApi(sp, services);
                            });
                          },
                          icon: const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                          label: const Text('ԱՎԵԼԱՑՆԵԼ ԾԱՌԱՅՈՒԹՅՈՒՆ', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminTheme.accentColor,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: services.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20.0),
                                child: Text('Ծառայություններ ավելացված չեն', style: TextStyle(color: AdminTheme.textSecondary)),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: services.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final s = services[index];
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: AdminTheme.darkBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AdminTheme.borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s['titleHy'] ?? s['titleEn'] ?? 'Service',
                                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${s['price']} • ${s['duration']}',
                                              style: const TextStyle(fontSize: 12, color: AdminTheme.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor, size: 20),
                                        onPressed: () {
                                          _showAdminAddEditServiceModal(s, (updatedService) async {
                                            setDialogState(() {
                                              services[index] = updatedService;
                                            });
                                            await _saveServicesToBackendApi(sp, services);
                                          });
                                        },
                                        tooltip: 'Փոփոխել',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: AdminTheme.errorColor, size: 20),
                                        onPressed: () async {
                                          setDialogState(() {
                                            services.removeAt(index);
                                          });
                                          await _saveServicesToBackendApi(sp, services);
                                        },
                                        tooltip: 'Ջնջել',
                                      ),
                                    ],
                                  ),
                                );
                              },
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
}

// ─── _AdminAddSocialLinkWidget ─────────────────────────────────────────────

class _AdminAddSocialLinkWidget extends StatefulWidget {
  final Future<void> Function(String url, SocialPlatform? platform) onAdd;

  const _AdminAddSocialLinkWidget({required this.onAdd});

  @override
  State<_AdminAddSocialLinkWidget> createState() => _AdminAddSocialLinkWidgetState();
}

class _AdminAddSocialLinkWidgetState extends State<_AdminAddSocialLinkWidget> {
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
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                style: const TextStyle(color: AdminTheme.textPrimary, fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'https://instagram.com/username',
                  hintStyle: TextStyle(color: AdminTheme.textSecondary, fontSize: 12),
                  prefixIcon: Icon(Icons.link_rounded, color: AdminTheme.textSecondary, size: 18),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
                onChanged: (val) {
                  setState(() => _detectedPlatform = SocialHelper.detectPlatform(val));
                },
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 40,
              child: ElevatedButton.icon(
                onPressed: _isAdding ? null : () async {
                  final url = _urlController.text.trim();
                  if (url.isEmpty) return;
                  setState(() => _isAdding = true);
                  await widget.onAdd(url, _detectedPlatform);
                  setState(() {
                    _isAdding = false;
                    _urlController.clear();
                    _detectedPlatform = null;
                  });
                },
                icon: _isAdding
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                label: const Text('Ավել.', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF29A9EA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
