import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../core/constants.dart';
import '../../models/user_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Check if this is admin credentials
      final isAdminCredential = email == AppConstants.adminEmail &&
          password == AppConstants.adminPassword;

      UserCredential? userCredential;

      if (isAdminCredential) {
        // Handle admin login - create account if doesn't exist
        try {
          userCredential = await _authService.signIn(
            email: email,
            password: password,
          );
        } catch (e) {
          // If admin account doesn't exist, create it
          if (e.toString().contains('user-not-found') ||
              e.toString().contains('wrong-password') ||
              e.toString().contains('invalid-credential')) {
            userCredential = await _createAdminAccount();
          } else {
            rethrow;
          }
        }

        // Ensure admin user exists in Firestore (non-blocking)
        if (userCredential?.user != null) {
          _ensureAdminUserExists(userCredential!.user!.uid).catchError((e) {
            // Ignore errors - will sync when online
          });
        }
      } else {
        // Regular user login
        userCredential = await _authService.signIn(
          email: email,
          password: password,
        );
      }

      if (!mounted) return;

      final user = userCredential?.user ?? _authService.currentUser;
      if (user != null) {
        // Save user email to local storage for offline access
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', user.email ?? '');
        await prefs.setString('user_id', user.uid);

        // If admin credentials, go directly to admin panel (no network needed)
        if (isAdminCredential) {
          await prefs.setString('user_role', 'admin');
          await prefs.setString('user_status', 'approved');
          // Try to ensure admin exists in Firestore (non-blocking)
          _ensureAdminUserExists(user.uid).catchError((e) {
            // Ignore errors - will sync when online
          });
          context.go('/admin');
          return;
        }

        // Try to get user data from Firestore (with short timeout)
        UserModel? userData;
        try {
          userData = await _authService
              .getUserData(user.uid)
              .timeout(
                const Duration(seconds: 3),
                onTimeout: () => null,
              );
        } catch (e) {
          // Network error - try to use cached data
          userData = null;
        }

        if (userData != null) {
          // Save to cache
          await prefs.setString('user_role', userData.role.toString().split('.').last);
          await prefs.setString('user_status', userData.status.toString().split('.').last);
          
          final role = userData.role.toString().split('.').last;
          
          // Admin roles don't need approval check
          if (role == 'admin' ||
              role == 'moderator' ||
              role == 'support' ||
              role == 'finance') {
            context.go('/admin');
            return;
          }

          // Regular users need approval
          if (userData.status.toString().split('.').last != 'approved') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Your account is pending approval'),
              ),
            );
            setState(() => _isLoading = false);
            return;
          }

          // Regular users need onboarding if not completed
          if (userData.city == null || userData.favoriteCategories.isEmpty) {
            context.go('/onboarding');
            return;
          }

          context.go('/home');
        } else {
          // Firestore unavailable - try to use cached role
          final cachedRole = prefs.getString('user_role');
          final cachedStatus = prefs.getString('user_status');
          
          if (cachedRole != null && cachedStatus == 'approved') {
            // Use cached data
            if (cachedRole == 'admin' ||
                cachedRole == 'moderator' ||
                cachedRole == 'support' ||
                cachedRole == 'finance') {
              context.go('/admin');
              return;
            } else {
              context.go('/home');
              return;
            }
          }
          
          // No cached data and no network - show message but allow basic navigation
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No internet connection. Some features may be limited.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          
          // Default to home for regular users
          context.go('/home');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<UserCredential> _createAdminAccount() async {
    // Create admin account in Firebase Auth
    final userCredential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
      email: AppConstants.adminEmail,
      password: AppConstants.adminPassword,
    );

    // Update display name
    if (userCredential.user != null) {
      try {
        await userCredential.user!.updateDisplayName(AppConstants.adminDisplayName);
      } catch (e) {
        // Continue even if display name update fails
      }
    }

    return userCredential;
  }

  Future<void> _ensureAdminUserExists(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 5));

      if (!userDoc.exists) {
        // Create admin user in Firestore
        final adminUser = UserModel(
          id: userId,
          email: AppConstants.adminEmail,
          displayName: AppConstants.adminDisplayName,
          role: UserRole.admin,
          status: UserStatus.approved,
          createdAt: DateTime.now(),
          approvedAt: DateTime.now(),
        );

        await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .set(adminUser.toFirestore())
            .timeout(const Duration(seconds: 5));
      } else {
        // Update existing user to ensure admin role and approved status
        await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .update({
          'role': 'admin',
          'status': 'approved',
          'approvedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 5));
      }
    } catch (e) {
      // If Firestore update fails, continue - it will sync later
      // Admin can still login via Firebase Auth
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 80,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'BorrowBox',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Welcome back!',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    child: const Text('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login'),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    TextButton(
                      onPressed: () => context.push('/signup'),
                      child: const Text('Sign Up'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    // Show message that admin needs to enter credentials manually
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter admin credentials manually to access admin panel'),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  },
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('Admin Panel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange,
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

