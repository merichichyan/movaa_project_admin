import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../../core/utils/error_formatter.dart';
import '../../data/user_model.dart';

class UsersTab extends StatefulWidget {
  final ApiClient apiClient;

  const UsersTab({super.key, required this.apiClient});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  List<UserModel> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _statusFilter = 'All'; // All, Active, Blocked

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      final response = await widget.apiClient.dio.get('/users');
      final list = (response.data as List).map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {
        _users = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Օգտատերերի ցուցակը բեռնելիս սխալ․ ${ErrorFormatter.format(e)}'),
            backgroundColor: AdminTheme.errorColor,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleBlock(UserModel user) async {
    final newBlockedState = !user.isBlocked;
    try {
      await widget.apiClient.dio.post(
        '/users/${user.id}/block',
        data: {'isBlocked': newBlockedState},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newBlockedState ? '${user.fullName} արգելափակվեց' : '${user.fullName} արգելաբացվեց'),
            backgroundColor: newBlockedState ? AdminTheme.warningColor : AdminTheme.successColor,
          ),
        );
        _fetchUsers();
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

  void _showChangePasswordDialog(UserModel user) {
    final passwordController = TextEditingController();
    bool isObscured = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Փոխել գաղտնաբառը - ${user.fullName}'),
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
                  await widget.apiClient.dio.post(
                    '/users/${user.id}/password',
                    data: {'newPassword': newPass},
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Գաղտնաբառը հաջողությամբ փոխվեց ${user.fullName}-ի համար'),
                        backgroundColor: AdminTheme.successColor,
                      ),
                    );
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

  void _showEditUserDialog(UserModel user) {
    final nameController = TextEditingController(text: user.fullName);
    final phoneController = TextEditingController(text: user.phone);
    final emailController = TextEditingController(text: user.email);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AdminTheme.borderColor)),
        title: Text('Խմբագրել օգտատիրոջը - ${user.fullName}', style: const TextStyle(color: AdminTheme.textPrimary, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Անուն Ազգանուն',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Հեռախոսահամար *',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Էլ․ փոստ',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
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
              final newName = nameController.text.trim();
              final newPhone = phoneController.text.trim();
              final newEmail = emailController.text.trim();

              if (newPhone.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Հեռախոսահամարը պարտադիր է:'), backgroundColor: AdminTheme.errorColor),
                );
                return;
              }

              Navigator.pop(ctx);
              try {
                await widget.apiClient.dio.put(
                  '/users/${user.id}',
                  data: {
                    'fullName': newName,
                    'phone': newPhone,
                    'email': newEmail.isNotEmpty ? newEmail : null,
                  },
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Օգտատիրոջ տվյալները հաջողությամբ թարմացվեցին'),
                      backgroundColor: AdminTheme.successColor,
                    ),
                  );
                  _fetchUsers();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Տվյալների թարմացման սխալ․ ${ErrorFormatter.format(e)}'),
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
    );
  }

  void _showUserDetailsDialog(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AdminTheme.accentColor.withValues(alpha: 0.2),
              child: Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U'),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(user.fullName)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('ID', user.id),
              _detailRow('Հեռախոս', user.phone),
              _detailRow('Էլ․ փոստ', user.email.isNotEmpty ? user.email : '—'),
              _detailRow('Դեր (Role)', user.role),
              _detailRow('Կարգավիճակ', user.isBlocked ? 'Արգելափակված (Blocked)' : 'Ակտիվ (Active)'),
              _detailRow('Օնբորդինգ', user.isOnboardingCompleted ? 'Ավարտված' : 'Չավարտված'),
              _detailRow('Գրանցման ամսաթիվ', user.createdAt ?? '—'),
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



  List<UserModel> get _allRegularUsers {
    return _users.where((u) {
      final r = u.role.toLowerCase();
      return r != 'salon' && r != 'specialist';
    }).toList();
  }

  List<UserModel> get _filteredUsers {
    return _allRegularUsers.where((user) {
      final matchesQuery = user.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.phone.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_statusFilter == 'Active') {
        return matchesQuery && !user.isBlocked;
      } else if (_statusFilter == 'Blocked') {
        return matchesQuery && user.isBlocked;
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
    final filtered = _filteredUsers;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Actions Bar
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Օգտատերերի Կառավարում',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                  ),
                  Text(
                    'Ընդհանուր՝ ${_allRegularUsers.length} օգտատեր',
                    style: const TextStyle(fontSize: 13, color: AdminTheme.textSecondary),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh, color: AdminTheme.accentColor),
                onPressed: _fetchUsers,
                tooltip: 'Թարմացնել ցուցակը',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Filters Bar
          Row(
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: const InputDecoration(
                    hintText: 'Որոնել ըստ անվան, հեռախոսի կամ էլ․ փոստի...',
                    prefixIcon: Icon(Icons.search, color: AdminTheme.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              _buildStatusFilterToggle(),
            ],
          ),
          const SizedBox(height: 20),

          // Table / Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AdminTheme.accentColor))
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Օգտատերեր չեն գտնվել',
                          style: TextStyle(color: AdminTheme.textSecondary, fontSize: 16),
                        ),
                      )
                    : Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (ctx, i) => const Divider(height: 1, color: AdminTheme.borderColor),
                          itemBuilder: (ctx, i) {
                            final user = filtered[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: user.isBlocked
                                    ? AdminTheme.errorColor.withValues(alpha: 0.2)
                                    : AdminTheme.accentColor.withValues(alpha: 0.2),
                                child: Icon(
                                  user.isBlocked ? Icons.block_rounded : Icons.person,
                                  color: user.isBlocked ? AdminTheme.errorColor : AdminTheme.accentColor,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    user.fullName.isNotEmpty ? user.fullName : user.phone,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: user.role == 'admin'
                                          ? Colors.purple.withValues(alpha: 0.2)
                                          : Colors.blue.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      user.role.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: user.role == 'admin' ? Colors.purpleAccent : Colors.blueAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                '${user.phone} • ${user.email.isNotEmpty ? user.email : "No Email"}',
                                style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Block Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: user.isBlocked
                                          ? AdminTheme.errorColor.withValues(alpha: 0.2)
                                          : AdminTheme.successColor.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      user.isBlocked ? 'Արգելափակված' : 'Ակտիվ',
                                      style: TextStyle(
                                        color: user.isBlocked ? AdminTheme.errorColor : AdminTheme.successColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // View Details Button
                                  IconButton(
                                    icon: const Icon(Icons.info_outline, color: AdminTheme.textSecondary),
                                    onPressed: () => _showUserDetailsDialog(user),
                                    tooltip: 'Տեսնել տվյալները',
                                  ),
                                  // Edit User Button (Phone, Email, FullName)
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: AdminTheme.accentColor),
                                    onPressed: () => _showEditUserDialog(user),
                                    tooltip: 'Խմբագրել տվյալները (Հեռախոս, Էլ. փոստ)',
                                  ),
                                  // Change Password Button
                                  IconButton(
                                    icon: const Icon(Icons.key_outlined, color: AdminTheme.warningColor),
                                    onPressed: () => _showChangePasswordDialog(user),
                                    tooltip: 'Փոխել գաղտնաբառը',
                                  ),
                                  // Block/Unblock Toggle Button
                                  IconButton(
                                    icon: Icon(
                                      user.isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                                      color: user.isBlocked ? AdminTheme.successColor : AdminTheme.errorColor,
                                    ),
                                    onPressed: () => _toggleBlock(user),
                                    tooltip: user.isBlocked ? 'Արգելաբացել' : 'Արգելափակել',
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
