import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _authService = AuthService();
  bool _isCheckingAuth = true;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    final user = _authService.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to access admin panel'),
            backgroundColor: Colors.orange,
          ),
        );
        context.go('/login');
      }
      return;
    }

    // Check cached role first (works offline)
    final prefs = await SharedPreferences.getInstance();
    final cachedRole = prefs.getString('user_role');
    final cachedEmail = prefs.getString('user_email');
    
    // If admin credentials match, allow access
    if (cachedEmail == AppConstants.adminEmail && 
        (cachedRole == 'admin' || user.email == AppConstants.adminEmail)) {
      if (mounted) {
        setState(() => _isCheckingAuth = false);
      }
      return;
    }

    // Try to get user data from Firestore (with timeout)
    try {
      final userData = await _authService
          .getUserData(user.uid)
          .timeout(
            const Duration(seconds: 3),
            onTimeout: () => null,
          );
      
      if (userData != null) {
        // Save to cache
        await prefs.setString('user_role', userData.role.toString().split('.').last);
        await prefs.setString('user_status', userData.status.toString().split('.').last);
        
        final role = userData.role.toString().split('.').last;
        if (role != 'admin' &&
            role != 'moderator' &&
            role != 'support' &&
            role != 'finance') {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You do not have permission to access admin panel'),
                backgroundColor: Colors.red,
              ),
            );
            context.go('/home');
          }
          return;
        }
      } else {
        // Firestore unavailable - check cached role
        if (cachedRole != null &&
            (cachedRole == 'admin' ||
                cachedRole == 'moderator' ||
                cachedRole == 'support' ||
                cachedRole == 'finance')) {
          // Use cached role
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Unable to verify admin access. Please check your connection.'),
                backgroundColor: Colors.orange,
              ),
            );
            context.go('/home');
          }
          return;
        }
      }
    } catch (e) {
      // Network error - use cached role if available
      if (cachedRole != null &&
          (cachedRole == 'admin' ||
              cachedRole == 'moderator' ||
              cachedRole == 'support' ||
              cachedRole == 'finance')) {
        // Allow access with cached role
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to verify admin access. Please check your connection.'),
              backgroundColor: Colors.orange,
            ),
          );
          context.go('/home');
        }
        return;
      }
    }

    if (mounted) {
      setState(() => _isCheckingAuth = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAuth) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            context.go('/login');
          },
        ),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        children: [
          _AdminCard(
            title: 'User Approval',
            icon: Icons.people_outline,
            color: Colors.blue,
            onTap: () => context.push('/admin/user-approval'),
            countStream: FirebaseFirestore.instance
                .collection(AppConstants.usersCollection)
                .where('status', isEqualTo: 'pending')
                .snapshots()
                .map((snapshot) => snapshot.docs.length),
          ),
          _AdminCard(
            title: 'Item Moderation',
            icon: Icons.inventory_2_outlined,
            color: Colors.orange,
            onTap: () => context.push('/admin/item-moderation'),
            countStream: FirebaseFirestore.instance
                .collection(AppConstants.itemsCollection)
                .where('status', isEqualTo: 'pending')
                .snapshots()
                .map((snapshot) => snapshot.docs.length),
          ),
          _AdminCard(
            title: 'Booking Oversight',
            icon: Icons.book_outlined,
            color: Colors.green,
            onTap: () => context.push('/admin/booking-oversight'),
            countStream: FirebaseFirestore.instance
                .collection(AppConstants.bookingsCollection)
                .where('isLocked', isEqualTo: true)
                .snapshots()
                .map((snapshot) => snapshot.docs.length),
          ),
          _AdminCard(
            title: 'Disputes',
            icon: Icons.gavel_outlined,
            color: Colors.red,
            onTap: () => context.push('/admin/disputes'),
            countStream: FirebaseFirestore.instance
                .collection(AppConstants.disputesCollection)
                .where('status', whereIn: ['open', 'inReview'])
                .snapshots()
                .map((snapshot) => snapshot.docs.length),
          ),
          _AdminCard(
            title: 'Wallet Controls',
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.purple,
            onTap: () => context.push('/admin/wallet-controls'),
          ),
          _AdminCard(
            title: 'Reviews Moderation',
            icon: Icons.reviews_outlined,
            color: Colors.teal,
            onTap: () => context.push('/admin/reviews-moderation'),
            countStream: FirebaseFirestore.instance
                .collection(AppConstants.reviewsCollection)
                .where('status', isEqualTo: 'reported')
                .snapshots()
                .map((snapshot) => snapshot.docs.length),
          ),
          _AdminCard(
            title: 'Analytics',
            icon: Icons.analytics_outlined,
            color: Colors.indigo,
            onTap: () => context.push('/admin/analytics'),
          ),
          _AdminCard(
            title: 'Audit Logs',
            icon: Icons.history,
            color: Colors.grey,
            onTap: () {
              // Navigate to audit logs
            },
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final Stream<int>? countStream;

  const _AdminCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    this.countStream,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (countStream != null) ...[
                const SizedBox(height: 8),
                StreamBuilder<int>(
                  stream: countStream,
                  builder: (context, snapshot) {
                    final count = snapshot.data ?? 0;
                    if (count > 0) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$count pending',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

