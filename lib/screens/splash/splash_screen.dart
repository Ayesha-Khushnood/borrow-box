import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final user = _authService.currentUser;
    if (user == null) {
      context.go('/login');
      return;
    }

    final userData = await _authService.getUserData(user.uid);
    if (userData == null) {
      context.go('/login');
      return;
    }

    if (userData.status.toString().split('.').last != 'approved') {
      context.go('/login');
      return;
    }

    if (userData.city == null || userData.favoriteCategories.isEmpty) {
      context.go('/onboarding');
      return;
    }

    if (userData.role.toString().split('.').last == 'admin' ||
        userData.role.toString().split('.').last == 'moderator' ||
        userData.role.toString().split('.').last == 'support' ||
        userData.role.toString().split('.').last == 'finance') {
      context.go('/admin');
      return;
    }

    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 100,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              'BorrowBox',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

