import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';

class PhoneRequestsTab extends StatefulWidget {
  final ApiClient apiClient;

  const PhoneRequestsTab({super.key, required this.apiClient});

  @override
  State<PhoneRequestsTab> createState() => _PhoneRequestsTabState();
}

class _PhoneRequestsTabState extends State<PhoneRequestsTab> {
  List<dynamic> _phoneRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPhoneRequests();
  }

  Future<void> _fetchPhoneRequests() async {
    setState(() => _isLoading = true);
    try {
      Response response;
      try {
        response = await widget.apiClient.dio.get('/phone-requests');
      } catch (_) {
        try {
          response = await widget.apiClient.dio.get('/phone-change-requests');
        } catch (_) {
          response = await widget.apiClient.dio.get('/specialist-phone-requests');
        }
      }
      if (mounted && response.data is List) {
        setState(() {
          _phoneRequests = response.data as List;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _approvePhoneRequest(dynamic req) async {
    final reqId = req['id'] ?? req['Id'];

    try {
      try {
        await widget.apiClient.dio.post('/phone-requests/$reqId/approve');
      } catch (_) {
        try {
          await widget.apiClient.dio.post('/phone-change-requests/$reqId/approve');
        } catch (_) {
          await widget.apiClient.dio.post('/specialist-phone-requests/$reqId/approve');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Հայտը հաջողությամբ հաստատվեց: Հեռախոսահամարները թարմացվեցին:'),
            backgroundColor: AdminTheme.successColor,
          ),
        );
        _fetchPhoneRequests();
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
    
    final displayName = req['userName'] ?? req['UserName'] ??
        req['specialistName'] ?? req['SpecialistName'] ??
        req['salonName'] ?? req['SalonName'] ??
        req['name'] ?? req['Name'] ??
        req['userFullName'] ?? req['UserFullName'] ?? 'Օգտատեր / Սրահ';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AdminTheme.borderColor)),
        title: Text('Մերժել հայտը - $displayName', style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold)),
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
                        '⚠️ Անպայման կապվեք տվյալ դիմորդի (սրահի / մասնագետի / օգտատիրոջ) հետ, բացատրեք, թե ինչու եք մերժել:',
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
                  final selectedNote = reasonHy.isNotEmpty ? reasonHy : (reasonEn.isNotEmpty ? reasonEn : reasonRu);
                  final payload = {
                    'noteHy': reasonHy,
                    'noteEn': reasonEn,
                    'noteRu': reasonRu,
                    'note': selectedNote,
                    'rejectionNote': selectedNote,
                    'reason': selectedNote,
                  };

                  try {
                    try {
                      await widget.apiClient.dio.post(
                        '/phone-requests/$reqId/reject',
                        data: payload,
                      );
                    } catch (_) {
                      try {
                        await widget.apiClient.dio.post(
                          '/phone-change-requests/$reqId/reject',
                          data: payload,
                        );
                      } catch (_) {
                        await widget.apiClient.dio.post(
                          '/specialist-phone-requests/$reqId/reject',
                          data: payload,
                        );
                      }
                    }
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Հայտը մերժվեց: Պատճառն ուղարկվեց դիմորդին:'),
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
                child: const Text('ՄԵՐԺԵԼ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingRequests = _phoneRequests.where((r) => r['status'] == 'Pending' || r['Status'] == 'Pending').toList();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.phone_android_rounded, color: AdminTheme.warningColor, size: 28),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📱 Հեռախոսահամարների փոփոխման հայտեր',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Սպասվող հայտեր՝ ${pendingRequests.length}',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: AdminTheme.accentColor, size: 24),
                onPressed: _fetchPhoneRequests,
                tooltip: 'Թարմացնել հայտերը',
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : pendingRequests.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(36),
                        decoration: BoxDecoration(
                          color: AdminTheme.cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AdminTheme.borderColor),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline_rounded, color: AdminTheme.successColor, size: 56),
                            SizedBox(height: 16),
                            Text('Այս պահին չկան սպասվող հայտեր', style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: pendingRequests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final req = pendingRequests[index];
                          final displayName = req['userName'] ?? req['UserName'] ??
                              req['specialistName'] ?? req['SpecialistName'] ??
                              req['salonName'] ?? req['SalonName'] ??
                              req['name'] ?? req['Name'] ??
                              req['userFullName'] ?? req['UserFullName'] ?? 'Օգտատեր / Սրահ';
                          final oldPhone = req['oldPrimaryPhone'] ?? req['OldPrimaryPhone'] ?? '—';
                          final newPhone = req['newPrimaryPhone'] ?? req['NewPrimaryPhone'] ?? '—';
                          final oldAddJson = req['oldAdditionalPhonesJson'] ?? req['OldAdditionalPhonesJson'] ?? '[]';
                          final newAddJson = req['newAdditionalPhonesJson'] ?? req['NewAdditionalPhonesJson'] ?? '[]';

                          String rawRole = (req['role'] ?? req['Role'] ?? req['userRole'] ?? req['UserRole'] ?? req['type'] ?? req['Type'] ?? req['userType'] ?? req['UserType'] ?? '').toString().toUpperCase();
                          if (rawRole.isEmpty) {
                            final nameLower = displayName.toLowerCase();
                            if (nameLower.contains('սրահ') || nameLower.contains('salon') || nameLower.contains('beauty')) {
                              rawRole = 'SALON';
                            } else {
                              rawRole = 'SPECIALIST';
                            }
                          }

                          String roleBadgeText = 'USER';
                          Color roleBadgeColor = AdminTheme.infoColor;

                          if (rawRole.contains('SALON')) {
                            roleBadgeText = 'SALON';
                            roleBadgeColor = Colors.purpleAccent;
                          } else if (rawRole.contains('SPECIALIST')) {
                            roleBadgeText = 'SPECIALIST';
                            roleBadgeColor = AdminTheme.warningColor;
                          }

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
                            padding: const EdgeInsets.all(20),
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
                                    const Icon(Icons.person_outline, color: AdminTheme.accentColor, size: 22),
                                    const SizedBox(width: 8),
                                    Text(displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary)),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: roleBadgeColor.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: roleBadgeColor.withValues(alpha: 0.6)),
                                      ),
                                      child: Text(
                                        roleBadgeText,
                                        style: TextStyle(color: roleBadgeColor, fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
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
                                    // Left Box: Old Data
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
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
                                    // Right Box: New Data
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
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
          ),
        ],
      ),
    );
  }
}
