import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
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

