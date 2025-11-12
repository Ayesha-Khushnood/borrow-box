import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants.dart';
import '../../models/booking_model.dart';

class BookingOversightScreen extends StatelessWidget {
  const BookingOversightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Oversight'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection(AppConstants.bookingsCollection)
            .where('isLocked', isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final bookings = snapshot.data?.docs ?? [];

          if (bookings.isEmpty) {
            return const Center(child: Text('No locked bookings'));
          }

          // Sort by createdAt descending (client-side to avoid index requirement)
          final sortedBookings = bookings.toList()
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aDate = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              final bDate = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(1970);
              return bDate.compareTo(aDate);
            });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedBookings.length,
            itemBuilder: (context, index) {
              final booking = BookingModel.fromFirestore(sortedBookings[index]);
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  title: Text('Booking #${booking.id.substring(0, 8)}'),
                  subtitle: Text(booking.lockReason ?? 'Locked'),
                  trailing: const Icon(Icons.lock),
                  onTap: () {
                    context.push('/booking/${booking.id}');
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

