import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/wallet_service.dart';
import '../../services/notification_service.dart';
import '../../models/booking_model.dart';
import '../../models/item_model.dart';
import '../../models/user_model.dart';
import '../../core/constants.dart';

class BookingDetailScreen extends StatefulWidget {
  final String bookingId;

  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  final _walletService = WalletService();
  final _notificationService = NotificationService();

  BookingModel? _booking;
  ItemModel? _item;
  UserModel? _currentUser;
  UserModel? _otherUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    try {
      final booking = await _firestoreService.getBooking(widget.bookingId);
      if (booking != null && mounted) {
        setState(() {
          _booking = booking;
        });
        await Future.wait([
          _loadItem(booking.itemId),
          _loadCurrentUser(),
          _loadOtherUser(booking),
        ]);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading booking: $e')),
        );
      }
    }
  }

  Future<void> _loadItem(String itemId) async {
    try {
      final item = await _firestoreService.getItem(itemId);
      if (mounted) {
        setState(() {
          _item = item;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _loadCurrentUser() async {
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

  Future<void> _loadOtherUser(BookingModel booking) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final otherUserId =
          user.uid == booking.borrowerId ? booking.ownerId : booking.borrowerId;
      final otherUser = await _authService.getUserData(otherUserId);
      if (mounted) {
        setState(() {
          _otherUser = otherUser;
        });
      }
    }
  }

  Future<void> _acceptBooking() async {
    if (_booking == null || _currentUser == null) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Booking'),
        content: const Text('Are you sure you want to accept this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Accept'),
          ),
        ],
      ),
    );

    if (result != true) return;

    try {
      await _firestoreService.updateBooking(widget.bookingId, {
        'status': BookingStatus.accepted.toString().split('.').last,
        'acceptedAt': DateTime.now(),
      });

      // Notify borrower
      await _notificationService.sendNotification(
        userId: _booking!.borrowerId,
        title: 'Booking Accepted',
        body: 'Your booking request has been accepted!',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking accepted'),
            backgroundColor: Colors.green,
          ),
        );
        _loadBooking();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _declineBooking() async {
    if (_booking == null) return;

    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for declining:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Decline'),
          ),
        ],
      ),
    );

    if (result != true || reasonController.text.trim().isEmpty) return;

    try {
      await _firestoreService.updateBooking(widget.bookingId, {
        'status': BookingStatus.declined.toString().split('.').last,
        'declinedAt': DateTime.now(),
        'declineReason': reasonController.text.trim(),
      });

      // Refund if payment was held
      if (_currentUser != null) {
        await _walletService.creditWallet(
          userId: _booking!.borrowerId,
          amount: _booking!.totalAmount,
          description: 'Refund for declined booking',
        );
      }

      // Notify borrower
      await _notificationService.sendNotification(
        userId: _booking!.borrowerId,
        title: 'Booking Declined',
        body: 'Your booking request has been declined.',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking declined'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadBooking();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _markPickedUp() async {
    if (_booking == null) return;

    try {
      await _firestoreService.updateBooking(widget.bookingId, {
        'status': BookingStatus.pickedUp.toString().split('.').last,
        'pickedUpAt': DateTime.now(),
      });

      // Deduct from borrower wallet
      await _walletService.debitWallet(
        userId: _booking!.borrowerId,
        amount: _booking!.totalAmount,
        description: 'Payment for booking',
        bookingId: _booking!.id,
      );

      // Credit owner wallet
      await _walletService.creditWallet(
        userId: _booking!.ownerId,
        amount: _booking!.totalAmount,
        description: 'Earnings from booking',
      );

      // Notify borrower
      await _notificationService.sendNotification(
        userId: _booking!.borrowerId,
        title: 'Item Picked Up',
        body: 'The item has been marked as picked up.',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item marked as picked up'),
            backgroundColor: Colors.green,
          ),
        );
        _loadBooking();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _markReturned() async {
    if (_booking == null) return;

    // Calculate late fee if overdue
    double lateFee = 0.0;
    if (_booking!.isOverdue) {
      final overdueDuration = _booking!.overdueDuration;
      if (overdueDuration != null) {
        final hours = overdueDuration.inHours;
        lateFee = hours * AppConstants.lateFeePerHour;
      }
    }

    try {
      await _firestoreService.updateBooking(widget.bookingId, {
        'status': BookingStatus.returned.toString().split('.').last,
        'returnedAt': DateTime.now(),
        'lateFee': lateFee,
      });

      if (lateFee > 0) {
        // Deduct late fee from borrower
        await _walletService.debitWallet(
          userId: _booking!.borrowerId,
          amount: lateFee,
          description: 'Late fee',
          bookingId: _booking!.id,
        );
      }

      // Notify owner
      await _notificationService.sendNotification(
        userId: _booking!.ownerId,
        title: 'Item Returned',
        body: 'The item has been returned.',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lateFee > 0
                  ? 'Item returned. Late fee: PKR ${lateFee.toStringAsFixed(0)}'
                  : 'Item returned',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _loadBooking();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _completeBooking() async {
    if (_booking == null) return;

    try {
      await _firestoreService.updateBooking(widget.bookingId, {
        'status': BookingStatus.completed.toString().split('.').last,
        'completedAt': DateTime.now(),
      });

      // Notify both parties
      await Future.wait([
        _notificationService.sendNotification(
          userId: _booking!.borrowerId,
          title: 'Booking Completed',
          body: 'Your booking has been completed. Please leave a review!',
        ),
        _notificationService.sendNotification(
          userId: _booking!.ownerId,
          title: 'Booking Completed',
          body: 'The booking has been completed. Please leave a review!',
        ),
      ]);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking completed'),
            backgroundColor: Colors.green,
          ),
        );
        _loadBooking();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking Details')),
        body: const Center(child: Text('Booking not found')),
      );
    }

    final isOwner = _currentUser?.id == _booking!.ownerId;
    final isBorrower = _currentUser?.id == _booking!.borrowerId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () {
              context.push('/chat/${_booking!.id}');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 16),
            if (_item != null) _buildItemInfo(),
            const SizedBox(height: 16),
            _buildBookingInfo(),
            const SizedBox(height: 16),
            if (_otherUser != null) _buildUserInfo(),
            const SizedBox(height: 16),
            _buildActions(isOwner, isBorrower),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final status = _booking!.status;
    Color statusColor;
    String statusText;

    switch (status) {
      case BookingStatus.requested:
        statusColor = Colors.orange;
        statusText = 'Pending Request';
        break;
      case BookingStatus.accepted:
        statusColor = Colors.blue;
        statusText = 'Accepted';
        break;
      case BookingStatus.declined:
        statusColor = Colors.red;
        statusText = 'Declined';
        break;
      case BookingStatus.pickedUp:
        statusColor = Colors.green;
        statusText = 'Picked Up';
        break;
      case BookingStatus.returned:
        statusColor = Colors.teal;
        statusText = 'Returned';
        break;
      case BookingStatus.completed:
        statusColor = Colors.grey;
        statusText = 'Completed';
        break;
      case BookingStatus.cancelled:
        statusColor = Colors.red;
        statusText = 'Cancelled';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: statusColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                    fontSize: 16,
                  ),
                ),
                if (_booking!.isOverdue)
                  const Text(
                    'OVERDUE',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Item',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_item!.title),
              subtitle: Text(_item!.category),
              trailing: TextButton(
                onPressed: () {
                  context.push('/item/${_item!.id}');
                },
                child: const Text('View Item'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Booking Information',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _InfoRow('Start Date', DateFormat('MMM dd, yyyy').format(_booking!.startDate)),
            _InfoRow('End Date', DateFormat('MMM dd, yyyy').format(_booking!.endDate)),
            _InfoRow('Days', _booking!.daysCount.toString()),
            _InfoRow('Total Amount', 'PKR ${_booking!.totalAmount.toStringAsFixed(0)}'),
            if (_booking!.deposit > 0)
              _InfoRow('Deposit', 'PKR ${_booking!.deposit.toStringAsFixed(0)}'),
            if (_booking!.lateFee > 0)
              _InfoRow('Late Fee', 'PKR ${_booking!.lateFee.toStringAsFixed(0)}',
                  isHighlight: true),
            if (_booking!.declineReason != null)
              _InfoRow('Decline Reason', _booking!.declineReason!),
          ],
        ),
      ),
    );
  }

  Widget _buildUserInfo() {
    final isOwner = _currentUser?.id == _booking!.ownerId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isOwner ? 'Borrower' : 'Owner',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(_otherUser!.displayName?[0] ?? '?'),
              ),
              title: Text(_otherUser!.displayName ?? 'Unknown'),
              subtitle: Row(
                children: [
                  const Icon(Icons.star, size: 16, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text('${_otherUser!.rating.toStringAsFixed(1)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(bool isOwner, bool isBorrower) {
    if (_booking!.isLocked) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'This booking is locked: ${_booking!.lockReason ?? "Under dispute"}',
            style: const TextStyle(color: Colors.red),
          ),
        ),
      );
    }

    final actions = <Widget>[];

    if (isOwner) {
      if (_booking!.status == BookingStatus.requested) {
        actions.addAll([
          ElevatedButton(
            onPressed: _acceptBooking,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Accept Booking'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _declineBooking,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Decline Booking'),
          ),
        ]);
      } else if (_booking!.status == BookingStatus.accepted) {
        actions.add(
          ElevatedButton(
            onPressed: _markPickedUp,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Mark as Picked Up'),
          ),
        );
      } else if (_booking!.status == BookingStatus.pickedUp) {
        actions.add(
          ElevatedButton(
            onPressed: _markReturned,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Mark as Returned'),
          ),
        );
      } else if (_booking!.status == BookingStatus.returned) {
        actions.add(
          ElevatedButton(
            onPressed: _completeBooking,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Complete Booking'),
          ),
        );
      }
    } else if (isBorrower) {
      if (_booking!.status == BookingStatus.accepted) {
        actions.add(
          ElevatedButton(
            onPressed: _markPickedUp,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Mark as Picked Up'),
          ),
        );
      } else if (_booking!.status == BookingStatus.pickedUp) {
        actions.add(
          ElevatedButton(
            onPressed: _markReturned,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Mark as Returned'),
          ),
        );
      }
    }

    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: actions,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlight;

  const _InfoRow(this.label, this.value, {this.isHighlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isHighlight ? Colors.red : null,
            ),
          ),
        ],
      ),
    );
  }
}

