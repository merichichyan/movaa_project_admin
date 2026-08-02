import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/translation_service.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../data/offer_model.dart';
import '../../../salons/data/salon_model.dart';
import '../../../specialists/data/specialist_model.dart';

class OffersTab extends StatefulWidget {
  final ApiClient apiClient;

  const OffersTab({super.key, required this.apiClient});

  @override
  State<OffersTab> createState() => _OffersTabState();
}

class _OffersTabState extends State<OffersTab> {
  List<OfferModel> _offers = [];
  List<SalonModel> _salons = [];
  List<SpecialistModel> _specialists = [];

  bool _isLoading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchOffersData();
  }

  Future<void> _fetchOffersData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final resOffers = await widget.apiClient.dio.get('/offers?activeOnly=false');
      if (resOffers.data is List) {
        _offers = (resOffers.data as List).map((e) => OfferModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching admin offers: $e');
    }

    try {
      final resSalons = await widget.apiClient.dio.get('/salons');
      if (resSalons.data is List) {
        _salons = (resSalons.data as List).map((e) => SalonModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching salons: $e');
    }

    try {
      final resSpecialists = await widget.apiClient.dio.get('/specialists');
      if (resSpecialists.data is List) {
        _specialists = (resSpecialists.data as List).map((e) => SpecialistModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching specialists: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleOfferActive(OfferModel offer) async {
    try {
      await widget.apiClient.dio.post(
        '/offers/${offer.id}/toggle',
        data: {'isBlocked': offer.isActive},
      );
      _fetchOffersData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Սխալ՝ $e'), backgroundColor: AdminTheme.warningColor),
        );
      }
    }
  }

  Future<void> _moveOffer(int currentIndex, int direction) async {
    final targetIndex = currentIndex + direction;
    if (targetIndex < 0 || targetIndex >= _offers.length) return;

    final item = _offers.removeAt(currentIndex);
    _offers.insert(targetIndex, item);
    setState(() {});

    try {
      final ids = _offers.map((e) => e.id).toList();
      await widget.apiClient.dio.post(
        '/offers/reorder',
        data: {'offerIds': ids},
      );
      _fetchOffersData();
    } catch (e) {
      debugPrint('Error reordering offers: $e');
    }
  }

  Future<void> _deleteOffer(OfferModel offer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ջնջե՞լ առաջարկը'),
        content: Text('Վստա՞հ եք, որ ցանկանում եք ջնջել «${offer.title}» զեղչի առաջարկը։'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Չեղարկել')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Ջնջել', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await widget.apiClient.dio.delete('/offers/${offer.id}');
        _fetchOffersData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ջնջման սխալ՝ $e'), backgroundColor: AdminTheme.warningColor),
          );
        }
      }
    }
  }

  void _showOfferModal({OfferModel? offer}) {
    final isEditing = offer != null;

    final titleHyController = TextEditingController(text: offer?.titleHy ?? offer?.title ?? '');
    final titleEnController = TextEditingController(text: offer?.titleEn ?? '');
    final titleRuController = TextEditingController(text: offer?.titleRu ?? '');

    final subtitleHyController = TextEditingController(text: offer?.subtitleHy ?? offer?.subtitle ?? '');
    final subtitleEnController = TextEditingController(text: offer?.subtitleEn ?? '');
    final subtitleRuController = TextEditingController(text: offer?.subtitleRu ?? '');

    final validUntilController = TextEditingController(text: offer?.validUntil ?? '');
    final orderIndexController = TextEditingController(text: offer?.orderIndex.toString() ?? '0');
    final discountPercentController = TextEditingController(text: offer?.discountPercent?.toString() ?? '20');

    String? selectedSalonId = offer?.salonId;
    String? selectedSalonName = offer?.salonName;

    String? selectedSpecialistId = offer?.specialistId;
    String? selectedSpecialistName = offer?.specialistName;

    bool isActive = offer?.isActive ?? true;
    bool isSubmitting = false;
    bool isTranslating = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(
                isEditing ? Icons.edit_note_rounded : Icons.local_offer_rounded,
                color: AdminTheme.accentColor,
              ),
              const SizedBox(width: 10),
              Text(
                isEditing ? 'Խմբագրել Զեղչի Առաջարկը' : 'Ավելացնել Նոր Զեղչ / Առաջարկ',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('1. Զեղչի Վերնագիր (Եռալեզու)', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.accentColor)),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: isTranslating
                            ? null
                            : () async {
                                setModalState(() => isTranslating = true);
                                try {
                                  if (titleHyController.text.trim().isNotEmpty) {
                                    titleEnController.text = await TranslationService.translate(titleHyController.text.trim(), targetLang: 'en', sourceLang: 'hy');
                                    titleRuController.text = await TranslationService.translate(titleHyController.text.trim(), targetLang: 'ru', sourceLang: 'hy');
                                  }
                                  if (subtitleHyController.text.trim().isNotEmpty) {
                                    subtitleEnController.text = await TranslationService.translate(subtitleHyController.text.trim(), targetLang: 'en', sourceLang: 'hy');
                                    subtitleRuController.text = await TranslationService.translate(subtitleHyController.text.trim(), targetLang: 'ru', sourceLang: 'hy');
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('✨ Ավտոմատ թարգմանությունը կատարվեց (Google Translate)!'), backgroundColor: AdminTheme.successColor),
                                    );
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
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleHyController,
                    decoration: const InputDecoration(labelText: 'Վերնագիր (Հայերեն)*', prefixIcon: Icon(Icons.language)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleEnController,
                    decoration: const InputDecoration(labelText: 'Title (English)', prefixIcon: Icon(Icons.language)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleRuController,
                    decoration: const InputDecoration(labelText: 'Заголовок (Русский)', prefixIcon: Icon(Icons.language)),
                  ),
                  const SizedBox(height: 18),

                  const Text('2. Ենթավերնագիր / Նկարագրություն', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.accentColor)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: subtitleHyController,
                    decoration: const InputDecoration(labelText: 'Ենթավերնագիր (Հայերեն)', prefixIcon: Icon(Icons.notes)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: subtitleEnController,
                    decoration: const InputDecoration(labelText: 'Subtitle (English)', prefixIcon: Icon(Icons.notes)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: subtitleRuController,
                    decoration: const InputDecoration(labelText: 'Подзаголовок (Русский)', prefixIcon: Icon(Icons.notes)),
                  ),
                  const SizedBox(height: 18),

                  const Text('3. Զեղչի Չափ (%)', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.accentColor)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: discountPercentController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Զեղչի % (օր. 20)',
                      hintText: '20',
                      prefixIcon: Icon(Icons.percent),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: validUntilController,
                    decoration: const InputDecoration(
                      labelText: 'Վերջնաժամկետ (օր. 21/10 կամ 2026-10-21) (Ոչ պարտադիր)',
                      hintText: '21/10',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),

                  const Text('4. Կապել Սրահի կամ Մասնագետի հետ', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.accentColor)),
                  const SizedBox(height: 8),

                  Builder(
                    builder: (context) {
                      final effectiveSalonId = (selectedSalonId != null && _salons.any((s) => s.id == selectedSalonId)) ? selectedSalonId : null;
                      final effectiveSpecialistId = (selectedSpecialistId != null && _specialists.any((sp) => sp.id == selectedSpecialistId)) ? selectedSpecialistId : null;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButtonFormField<String?>(
                            isExpanded: true,
                            initialValue: effectiveSalonId,
                            decoration: const InputDecoration(labelText: 'Ընտրել Սրահ (ըստ ցանկության)', prefixIcon: Icon(Icons.storefront)),
                            items: [
                              const DropdownMenuItem<String?>(value: null, child: Text('— Ոչ մեկը —', overflow: TextOverflow.ellipsis)),
                              ..._salons.map((s) => DropdownMenuItem<String?>(
                                    value: s.id,
                                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                                  )),
                            ],
                            onChanged: (val) {
                              setModalState(() {
                                selectedSalonId = val;
                                final foundList = _salons.where((element) => element.id == val).toList();
                                selectedSalonName = (val != null && foundList.isNotEmpty) ? foundList.first.name : null;
                              });
                            },
                          ),
                          const SizedBox(height: 10),

                          DropdownButtonFormField<String?>(
                            isExpanded: true,
                            initialValue: effectiveSpecialistId,
                            decoration: const InputDecoration(labelText: 'Ընտրել Մասնագետ (ըստ ցանկության)', prefixIcon: Icon(Icons.badge)),
                            items: [
                              const DropdownMenuItem<String?>(value: null, child: Text('— Ոչ մեկը —', overflow: TextOverflow.ellipsis)),
                              ..._specialists.map((sp) => DropdownMenuItem<String?>(
                                    value: sp.id,
                                    child: Text(sp.name, overflow: TextOverflow.ellipsis),
                                  )),
                            ],
                            onChanged: (val) {
                              setModalState(() {
                                selectedSpecialistId = val;
                                final foundList = _specialists.where((element) => element.id == val).toList();
                                selectedSpecialistName = (val != null && foundList.isNotEmpty) ? foundList.first.name : null;
                              });
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Չեղարկել'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final titleHy = titleHyController.text.trim();
                      if (titleHy.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Խնդրում ենք լրացնել վերնագիրը (Հայերեն)'), backgroundColor: AdminTheme.warningColor),
                        );
                        return;
                      }

                      setModalState(() {
                        isSubmitting = true;
                      });

                      // Auto translate empty fields on submit
                      String titleEn = titleEnController.text.trim();
                      if (titleEn.isEmpty) {
                        titleEn = await TranslationService.translate(titleHy, targetLang: 'en', sourceLang: 'hy');
                      }
                      String titleRu = titleRuController.text.trim();
                      if (titleRu.isEmpty) {
                        titleRu = await TranslationService.translate(titleHy, targetLang: 'ru', sourceLang: 'hy');
                      }

                      String subtitleHy = subtitleHyController.text.trim();
                      String subtitleEn = subtitleEnController.text.trim();
                      if (subtitleEn.isEmpty && subtitleHy.isNotEmpty) {
                        subtitleEn = await TranslationService.translate(subtitleHy, targetLang: 'en', sourceLang: 'hy');
                      }
                      String subtitleRu = subtitleRuController.text.trim();
                      if (subtitleRu.isEmpty && subtitleHy.isNotEmpty) {
                        subtitleRu = await TranslationService.translate(subtitleHy, targetLang: 'ru', sourceLang: 'hy');
                      }

                      final parsedPercent = double.tryParse(discountPercentController.text.trim());
                      final pctInt = parsedPercent?.toInt();

                      final badgeTextHy = pctInt != null ? '$pctInt% ԶԵՂՉ' : 'ՀԱՏՈՒԿ ԱՌԱՋԱՐԿ';
                      final badgeTextEn = pctInt != null ? '$pctInt% OFF' : 'SPECIAL OFFER';
                      final badgeTextRu = pctInt != null ? '$pctInt% СКИДКА' : 'СПЕЦИԱЛЬНОЕ ПРЕДЛОЖЕНИЕ';

                      final data = {
                        'title': titleHy,
                        'titleHy': titleHy,
                        'titleEn': titleEn,
                        'titleRu': titleRu,
                        'subtitle': subtitleHy,
                        'subtitleHy': subtitleHy,
                        'subtitleEn': subtitleEn,
                        'subtitleRu': subtitleRu,
                        'badgeText': badgeTextEn,
                        'badgeTextHy': badgeTextHy,
                        'badgeTextEn': badgeTextEn,
                        'badgeTextRu': badgeTextRu,
                        'discountPercent': parsedPercent,
                        'validUntil': validUntilController.text.trim().isNotEmpty ? validUntilController.text.trim() : null,
                        'orderIndex': int.tryParse(orderIndexController.text.trim()) ?? 0,
                        'salonId': selectedSalonId,
                        'salonName': selectedSalonName,
                        'specialistId': selectedSpecialistId,
                        'specialistName': selectedSpecialistName,
                        'isActive': isActive,
                      };

                      try {
                        if (isEditing) {
                          await widget.apiClient.dio.put('/offers/${offer.id}', data: data);
                        } else {
                          await widget.apiClient.dio.post('/offers', data: data);
                        }

                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isEditing ? 'Զեղչի առաջարկը թարմացվեց' : 'Նոր զեղչի առաջարկը ավելացվեց'),
                              backgroundColor: AdminTheme.successColor,
                            ),
                          );
                          _fetchOffersData();
                        }
                      } catch (e) {
                        setModalState(() {
                          isSubmitting = false;
                        });
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Պահպանման սխալ՝ $e'), backgroundColor: AdminTheme.warningColor),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.accentColor),
              child: Text(isEditing ? 'Պահպանել' : 'Ավելացնել', style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  List<OfferModel> get _filteredOffers {
    if (_searchQuery.trim().isEmpty) return _offers;
    final q = _searchQuery.trim().toLowerCase();
    return _offers.where((o) {
      return (o.titleHy?.toLowerCase().contains(q) ?? false) ||
          o.title.toLowerCase().contains(q) ||
          (o.salonName?.toLowerCase().contains(q) ?? false) ||
          (o.specialistName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredOffers;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Զեղչեր և Առաջարկներ (Offers / Discounts)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                  const SizedBox(height: 4),
                  Text('Կառավարեք գլխավոր էջում ցուցադրվող special offer բաններներն ու զեղչերը (${_offers.length})', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showOfferModal(),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text('Ավելացնել Զեղչ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search Bar
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Որոնել զեղչի առաջարկ ըստ վերնագրի կամ սրահի/մասնագետի անվան...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: AdminTheme.cardBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isEmpty ? 'Դեռևս ոչ մի զեղչի առաջարկ ավելացված չէ' : 'Ոչինչ չի գտնվել',
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final offer = filtered[i];
                          return Card(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 1.5,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              leading: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AdminTheme.accentColor.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.local_offer_rounded, color: AdminTheme.accentColor, size: 24),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    offer.titleHy ?? offer.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(width: 10),
                                  if (offer.discountPercent != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '-${offer.discountPercent!.toInt()}%',
                                        style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 11),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  if (offer.subtitleHy != null && offer.subtitleHy!.isNotEmpty)
                                    Text(offer.subtitleHy!, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (offer.salonName != null)
                                        Chip(
                                          avatar: const Icon(Icons.storefront, size: 14),
                                          label: Text('Սրահ՝ ${offer.salonName}', style: const TextStyle(fontSize: 11)),
                                          backgroundColor: Colors.purple.withValues(alpha: 0.08),
                                        ),
                                      if (offer.specialistName != null) ...[
                                        const SizedBox(width: 8),
                                        Chip(
                                          avatar: const Icon(Icons.badge, size: 14),
                                          label: Text('Մասնագետ՝ ${offer.specialistName}', style: const TextStyle(fontSize: 11)),
                                          backgroundColor: Colors.blue.withValues(alpha: 0.08),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                                    tooltip: 'Բարձրացնել (Վերև)',
                                    onPressed: i > 0 ? () => _moveOffer(i, -1) : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                                    tooltip: 'Իջեցնել (Ներքև)',
                                    onPressed: i < filtered.length - 1 ? () => _moveOffer(i, 1) : null,
                                  ),
                                  Switch(
                                    value: offer.isActive,
                                    activeThumbColor: AdminTheme.successColor,
                                    onChanged: (_) => _toggleOfferActive(offer),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded, color: Colors.blue),
                                    onPressed: () => _showOfferModal(offer: offer),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                                    onPressed: () => _deleteOffer(offer),
                                  ),
                                ],
                              ),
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
