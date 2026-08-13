import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/admin_theme.dart';
import '../../../auth/presentation/pages/admin_login_page.dart';
import '../../../categories/presentation/pages/categories_tab.dart';
import '../../../offers/presentation/pages/offers_tab.dart';
import '../../../resources/presentation/pages/salon_resources_tab.dart';
import '../../../salons/presentation/pages/salons_tab.dart';
import '../../../specialists/presentation/pages/phone_requests_tab.dart';
import '../../../specialists/presentation/pages/specialists_tab.dart';
import '../../../users/presentation/pages/users_tab.dart';

class AdminDashboardPage extends StatefulWidget {
  final ApiClient apiClient;

  const AdminDashboardPage({super.key, required this.apiClient});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _selectedIndex = 0; // 0: Users, 1: Salons, 2: Specialists, 3: Categories

  void _handleLogout() {
    widget.apiClient.clearToken();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AdminLoginPage(apiClient: widget.apiClient),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Left Navigation Sidebar
          Container(
            width: 240,
            color: AdminTheme.sidebarBg,
            child: Column(
              children: [
                // Header Logo
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AdminTheme.borderColor)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AdminTheme.accentColor.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings_rounded,
                          color: AdminTheme.accentColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MOVAA ADMIN',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Կառավարման վահանակ',
                            style: TextStyle(
                              fontSize: 11,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Navigation Menu Items
                _buildNavItem(0, Icons.people_alt_outlined, Icons.people_alt, '1․ Users (Օգտատերեր)'),
                _buildNavItem(1, Icons.storefront_outlined, Icons.storefront, '2․ Salons (Սրահներ)'),
                _buildNavItem(2, Icons.badge_outlined, Icons.badge, '3․ Specialists (Մասնագետներ)'),
                _buildNavItem(3, Icons.category_outlined, Icons.category, '4․ Categories (Կատեգորիաներ)'),
                _buildNavItem(4, Icons.local_offer_outlined, Icons.local_offer, '5․ Offers (Զեղչեր)'),
                _buildNavItem(5, Icons.chair_outlined, Icons.chair_rounded, '6․ Resources (Ռեսուրսներ)'),
                _buildNavItem(6, Icons.phone_android_outlined, Icons.phone_android_rounded, '7․ Phone Requests (Հեռախոսի հայտեր)'),

                const Spacer(),

                // Admin Info & Logout Button
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AdminTheme.darkBg.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminTheme.borderColor),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AdminTheme.accentColor,
                            child: Icon(Icons.person, size: 18, color: Colors.white),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'merichichyan',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Administrator',
                                  style: TextStyle(color: AdminTheme.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _handleLogout,
                          icon: const Icon(Icons.logout, size: 16, color: AdminTheme.errorColor),
                          label: const Text(
                            'ԵԼՔ (Logout)',
                            style: TextStyle(color: AdminTheme.errorColor, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AdminTheme.errorColor.withValues(alpha: 0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Divider
          const VerticalDivider(width: 1, color: AdminTheme.borderColor),

          // Main Content View
          Expanded(
            child: Column(
              children: [
                // Global Header Bar with Branch Switcher Context
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  decoration: const BoxDecoration(
                    color: AdminTheme.cardBg,
                    border: Border(bottom: BorderSide(color: AdminTheme.borderColor)),
                  ),
                  child: Row(
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Salon Management Platform',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
                          ),
                          Text(
                            'Multi-Branch Organization & Resource Control',
                            style: TextStyle(fontSize: 12, color: AdminTheme.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      UsersTab(apiClient: widget.apiClient),
                      SalonsTab(apiClient: widget.apiClient),
                      SpecialistsTab(apiClient: widget.apiClient),
                      CategoriesTab(apiClient: widget.apiClient),
                      OffersTab(apiClient: widget.apiClient),
                      SalonResourcesTab(apiClient: widget.apiClient),
                      PhoneRequestsTab(apiClient: widget.apiClient),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData unselectedIcon, IconData selectedIcon, String title) {
    final isSelected = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _selectedIndex = index),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? AdminTheme.accentColor.withValues(alpha: 0.15) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isSelected ? Border.all(color: AdminTheme.accentColor.withValues(alpha: 0.4)) : null,
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? selectedIcon : unselectedIcon,
                  color: isSelected ? AdminTheme.accentColor : AdminTheme.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AdminTheme.textPrimary : AdminTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
