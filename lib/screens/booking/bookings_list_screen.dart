import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/booking_model.dart';

class BookingsListScreen extends StatefulWidget {
  const BookingsListScreen({super.key});

  @override
  State<BookingsListScreen> createState() => _BookingsListScreenState();
}

class _BookingsListScreenState extends State<BookingsListScreen>
    with SingleTickerProviderStateMixin {
  final _firestoreService = FirestoreService();
  late TabController _tabController;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'As Borrower'),
            Tab(text: 'As Owner'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BookingsTab(
            userId: _currentUserId!,
            role: 'borrower',
            firestoreService: _firestoreService,
          ),
          _BookingsTab(
            userId: _currentUserId!,
            role: 'owner',
            firestoreService: _firestoreService,
          ),
        ],
      ),
    );
  }
}

class _BookingsTab extends StatelessWidget {
  final String userId;
  final String role;
  final FirestoreService firestoreService;

  const _BookingsTab({
    required this.userId,
    required this.role,
    required this.firestoreService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BookingModel>>(
      stream: firestoreService.getBookingsStream(
        userId: userId,
        role: role,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: ${snapshot.error}'),
              ],
            ),
          );
        }

        final bookings = snapshot.data ?? [];

        if (bookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.book_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No bookings yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          );
        }

        // Group bookings by status
        final requested = bookings
            .where((b) => b.status == BookingStatus.requested)
            .toList();
        final active = bookings
            .where((b) =>
                b.status == BookingStatus.accepted ||
                b.status == BookingStatus.pickedUp)
            .toList();
        final completed = bookings
            .where((b) => b.status == BookingStatus.completed)
            .toList();
        final others = bookings
            .where((b) =>
                b.status != BookingStatus.requested &&
                b.status != BookingStatus.accepted &&
                b.status != BookingStatus.pickedUp &&
                b.status != BookingStatus.completed)
            .toList();

        return RefreshIndicator(
          onRefresh: () async {
            // Refresh handled by stream
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (requested.isNotEmpty) ...[
                _SectionHeader('Pending Requests'),
                ...requested.map((booking) => _BookingCard(
                      booking: booking,
                      role: role,
                      onTap: () {
                        context.push('/booking/${booking.id}');
                      },
                    )),
                const SizedBox(height: 16),
              ],
              if (active.isNotEmpty) ...[
                _SectionHeader('Active'),
                ...active.map((booking) => _BookingCard(
                      booking: booking,
                      role: role,
                      onTap: () {
                        context.push('/booking/${booking.id}');
                      },
                    )),
                const SizedBox(height: 16),
              ],
              if (completed.isNotEmpty) ...[
                _SectionHeader('Completed'),
                ...completed.map((booking) => _BookingCard(
                      booking: booking,
                      role: role,
                      onTap: () {
                        context.push('/booking/${booking.id}');
                      },
                    )),
                const SizedBox(height: 16),
              ],
              if (others.isNotEmpty) ...[
                _SectionHeader('Other'),
                ...others.map((booking) => _BookingCard(
                      booking: booking,
                      role: role,
                      onTap: () {
                        context.push('/booking/${booking.id}');
                      },
                    )),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  final String role;
  final VoidCallback onTap;

  const _BookingCard({
    required this.booking,
    required this.role,
    required this.onTap,
  });

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.requested:
        return Colors.orange;
      case BookingStatus.accepted:
        return Colors.blue;
      case BookingStatus.declined:
        return Colors.red;
      case BookingStatus.pickedUp:
        return Colors.green;
      case BookingStatus.returned:
        return Colors.teal;
      case BookingStatus.completed:
        return Colors.grey;
      case BookingStatus.cancelled:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(booking.status);
    final statusText = booking.status.toString().split('.').last.toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Booking #${booking.id.substring(0, 8)}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('MMM dd').format(booking.startDate)} - ${DateFormat('MMM dd, yyyy').format(booking.endDate)}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: PKR ${booking.totalAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (booking.isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'OVERDUE',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
              if (booking.lateFee > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Late Fee: PKR ${booking.lateFee.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

