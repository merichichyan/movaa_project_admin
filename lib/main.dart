import 'package:flutter/material.dart';
import 'core/network/api_client.dart';
import 'core/theme/admin_theme.dart';
import 'features/auth/presentation/pages/admin_login_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final apiClient = ApiClient();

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
      home: AdminLoginPage(apiClient: apiClient),
    );
  }
}
