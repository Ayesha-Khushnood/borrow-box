import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/auth_service.dart';
import '../../models/user_model.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  UserModel? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userData = await _authService.getUserData(user.uid);
      if (mounted) {
        setState(() {
          _currentUser = userData;
        });
      }
    }
  }

  Future<void> _signOut() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _authService.signOut();
      if (mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // Navigate to edit profile
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primaryContainer,
                  ],
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: _currentUser!.profileImageUrl != null
                        ? CachedNetworkImageProvider(
                            _currentUser!.profileImageUrl!,
                          )
                        : null,
                    child: _currentUser!.profileImageUrl == null
                        ? const Icon(Icons.person, size: 50)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _currentUser!.displayName ?? 'No Name',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentUser!.email,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 32),
                          const SizedBox(height: 4),
                          Text(
                            _currentUser!.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_currentUser!.totalRatings} reviews',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.location_on_outlined,
                    title: 'Location',
                    subtitle: _currentUser!.city != null && _currentUser!.area != null
                        ? '${_currentUser!.city}, ${_currentUser!.area}'
                        : 'Not set',
                  ),
                  _ProfileTile(
                    icon: Icons.phone_outlined,
                    title: 'Phone',
                    subtitle: _currentUser!.phoneNumber ?? 'Not set',
                  ),
                  _ProfileTile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Wallet Balance',
                    subtitle: 'PKR ${_currentUser!.walletBalance.toStringAsFixed(2)}',
                    onTap: () => context.push('/wallet'),
                  ),
                  const Divider(),
                  _ProfileTile(
                    icon: Icons.book_outlined,
                    title: 'My Bookings',
                    subtitle: 'View all bookings',
                    onTap: () => context.push('/bookings'),
                  ),
                  _ProfileTile(
                    icon: Icons.inventory_2_outlined,
                    title: 'My Items',
                    subtitle: 'Manage your listed items',
                    onTap: () {
                      // Navigate to my items
                    },
                  ),
                  _ProfileTile(
                    icon: Icons.reviews_outlined,
                    title: 'Reviews',
                    subtitle: 'View your reviews',
                    onTap: () {
                      // Navigate to reviews
                    },
                  ),
                  const Divider(),
                  _ProfileTile(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    subtitle: 'App settings and preferences',
                    onTap: () {
                      // Navigate to settings
                    },
                  ),
                  _ProfileTile(
                    icon: Icons.help_outline,
                    title: 'Help & Support',
                    subtitle: 'Get help and contact support',
                    onTap: () {
                      // Navigate to help
                    },
                  ),
                  const Divider(),
                  _ProfileTile(
                    icon: Icons.logout,
                    title: 'Sign Out',
                    subtitle: 'Sign out of your account',
                    onTap: _signOut,
                    textColor: Colors.red,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? textColor;

  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Text(title, style: TextStyle(color: textColor)),
      subtitle: Text(subtitle),
      trailing: onTap != null
          ? Icon(Icons.chevron_right, color: textColor)
          : null,
      onTap: onTap,
    );
  }
}

