import 'package:flutter/material.dart';
import 'package:work_orders1/auth/auth_service.dart';
import 'package:work_orders1/pages/home_page.dart';
import 'package:work_orders1/utils/utils.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final authService = AuthService();

  void logout() async {
    await authService.signOut();
    if (mounted) {
      showSnackBar(context, "Logged out successfully.");
    }
  }

  @override
  Widget build(BuildContext context) {
    // We immediately navigate to the main dashboard/home screen after auth verification.
    // If you want a dedicated Profile screen, you would add user details here.
    return const HomePage();

    /* If you prefer a separate profile page:
    return Scaffold(
      appBar: AppBar(
        title: Text("Profile (${authService.getCurrentUserEmail() ?? 'N/A'})"),
        actions: [
          IconButton(onPressed: logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: const Center(
        child: Text("Welcome!"),
      ),
    );
    */
  }
}
