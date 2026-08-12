import 'package:flutter/material.dart';
import 'core/network/api_client.dart';
import 'core/theme/admin_theme.dart';
import 'features/auth/presentation/pages/admin_login_page.dart';
import 'features/dashboard/presentation/pages/admin_dashboard_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final apiClient = ApiClient();
  await apiClient.initSession();

  runApp(MovaaAdminApp(apiClient: apiClient));
}

class MovaaAdminApp extends StatelessWidget {
  final ApiClient apiClient;

  const MovaaAdminApp({super.key, required this.apiClient});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MO VAA - Admin Portal',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.darkTheme,
      home: apiClient.isAuthenticated
          ? AdminDashboardPage(apiClient: apiClient)
          : AdminLoginPage(apiClient: apiClient),
    );
  }
}
