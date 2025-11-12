import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatCard(
              title: 'Pending Signups',
              icon: Icons.people_outline,
              stream: FirebaseFirestore.instance
                  .collection(AppConstants.usersCollection)
                  .where('status', isEqualTo: 'pending')
                  .snapshots()
                  .map((snapshot) => snapshot.docs.length),
            ),
            const SizedBox(height: 16),
            _StatCard(
              title: 'Items Awaiting Moderation',
              icon: Icons.inventory_2_outlined,
              stream: FirebaseFirestore.instance
                  .collection(AppConstants.itemsCollection)
                  .where('status', isEqualTo: 'pending')
                  .snapshots()
                  .map((snapshot) => snapshot.docs.length),
            ),
            const SizedBox(height: 16),
            _StatCard(
              title: 'Active Bookings',
              icon: Icons.book_outlined,
              stream: FirebaseFirestore.instance
                  .collection(AppConstants.bookingsCollection)
                  .where('status', whereIn: ['accepted', 'pickedUp'])
                  .snapshots()
                  .map((snapshot) => snapshot.docs.length),
            ),
            const SizedBox(height: 16),
            _StatCard(
              title: 'Open Disputes',
              icon: Icons.gavel_outlined,
              stream: FirebaseFirestore.instance
                  .collection(AppConstants.disputesCollection)
                  .where('status', whereIn: ['open', 'inReview'])
                  .snapshots()
                  .map((snapshot) => snapshot.docs.length),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Stream<int> stream;

  const _StatCard({
    required this.title,
    required this.icon,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<int>(
                    stream: stream,
                    builder: (context, snapshot) {
                      final count = snapshot.data ?? 0;
                      return Text(
                        count.toString(),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      );
                    },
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

