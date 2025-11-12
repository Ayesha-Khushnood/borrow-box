import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../models/item_model.dart';
import '../../models/user_model.dart';
import '../../models/booking_model.dart';
import '../../core/constants.dart';

class ItemDetailScreen extends StatefulWidget {
  final String itemId;

  const ItemDetailScreen({super.key, required this.itemId});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  final _notificationService = NotificationService();
  ItemModel? _item;
  UserModel? _owner;
  UserModel? _currentUser;
  bool _isLoading = true;
  bool _isCreatingBooking = false;
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;
  String? _selectedStartTime;
  String? _selectedEndTime;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadItem();
    _loadCurrentUser();
  }

  Future<void> _loadItem() async {
    try {
      final item = await _firestoreService.getItem(widget.itemId);
      if (item != null && mounted) {
        setState(() {
          _item = item;
          _isLoading = false;
        });
        _loadOwner(item.ownerId);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading item: $e')),
        );
      }
    }
  }

  Future<void> _loadOwner(String ownerId) async {
    try {
      final owner = await _authService.getUserData(ownerId);
      if (mounted) {
        setState(() {
          _owner = owner;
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

  Future<void> _selectDates() async {
    final now = DateTime.now();
    final firstDate = now;
    final lastDate = now.add(const Duration(days: AppConstants.maxAdvanceBookingDays));

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: _selectedStartDate != null && _selectedEndDate != null
          ? DateTimeRange(start: _selectedStartDate!, end: _selectedEndDate!)
          : null,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedStartDate = picked.start;
        _selectedEndDate = picked.end;
      });
    }
  }

  Future<void> _requestBooking() async {
    if (_item == null || _currentUser == null) return;

    if (_selectedStartDate == null || _selectedEndDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select dates')),
      );
      return;
    }

    if (_currentUser!.id == _item!.ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot book your own item')),
      );
      return;
    }

    final days = _selectedEndDate!.difference(_selectedStartDate!).inDays + 1;
    final totalAmount = _item!.pricePerDay * days;

    // TODO: Re-enable balance check when payment system is set up
    // For now, allow booking without balance check for testing
    /*
    if (_currentUser!.walletBalance < totalAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Insufficient balance. You need PKR ${totalAmount.toStringAsFixed(0)}'),
          action: SnackBarAction(
            label: 'Top Up',
            onPressed: () => context.push('/wallet'),
          ),
        ),
      );
      return;
    }
    */

    setState(() => _isCreatingBooking = true);

    try {
      // Create booking directly
      final booking = BookingModel(
        id: '',
        itemId: _item!.id,
        borrowerId: _currentUser!.id,
        ownerId: _item!.ownerId,
        startDate: _selectedStartDate!,
        endDate: _selectedEndDate!,
        startTime: _selectedStartTime,
        endTime: _selectedEndTime,
        status: BookingStatus.requested,
        createdAt: DateTime.now(),
        totalAmount: totalAmount,
        deposit: _item!.deposit,
      );

      final bookingId = await _firestoreService
          .createBooking(booking)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Booking creation timed out. Please check your internet connection.');
            },
          );

      // Notify owner about new booking request
      try {
        await _notificationService.sendNotification(
          userId: _item!.ownerId,
          title: 'New Booking Request',
          body: '${_currentUser!.displayName} wants to book "${_item!.title}"',
        );
      } catch (e) {
        // Continue even if notification fails
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking request sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to booking detail
      context.push('/booking/$bookingId');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating booking: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isCreatingBooking = false);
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

    if (_item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Item Details')),
        body: const Center(child: Text('Item not found')),
      );
    }

    final days = _selectedStartDate != null && _selectedEndDate != null
        ? _selectedEndDate!.difference(_selectedStartDate!).inDays + 1
        : 0;
    final totalAmount = _item!.pricePerDay * days;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _item!.imageUrls.isEmpty
                  ? Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.image_not_supported, size: 64),
                    )
                  : PageView.builder(
                      itemCount: _item!.imageUrls.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentImageIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        return CachedNetworkImage(
                          imageUrl: _item!.imageUrls[index],
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[300],
                            child: const Center(child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.image_not_supported),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              if (_item!.imageUrls.length > 1)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_currentImageIndex + 1}/${_item!.imageUrls.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _item!.title,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 20),
                            const SizedBox(width: 4),
                            Text(
                              _item!.rating.toStringAsFixed(1),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              ' (${_item!.totalRatings})',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.category_outlined,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        _item!.category,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.location_on_outlined,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _item!.address ?? 'Location not specified',
                          style: TextStyle(color: Colors.grey[600]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              'PKR ${_item!.pricePerDay.toStringAsFixed(0)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const Text('per day'),
                          ],
                        ),
                        if (_item!.creditRate > 0) ...[
                          Container(
                            width: 1,
                            height: 40,
                            color: Colors.grey[400],
                          ),
                          Column(
                            children: [
                              Text(
                                '${_item!.creditRate.toStringAsFixed(0)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                              const Text('credits'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _item!.description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  if (_item!.rules.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Rules',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ..._item!.rules.map((rule) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  size: 20, color: Colors.green),
                              const SizedBox(width: 8),
                              Expanded(child: Text(rule)),
                            ],
                          ),
                        )),
                  ],
                  if (_owner != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Owner',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundImage: _owner!.profileImageUrl != null
                            ? CachedNetworkImageProvider(_owner!.profileImageUrl!)
                            : null,
                        child: _owner!.profileImageUrl == null
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(_owner!.displayName ?? 'Unknown'),
                      subtitle: Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(_owner!.rating.toStringAsFixed(1)),
                          Text(
                            ' (${_owner!.totalRatings} reviews)',
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Select Dates',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _selectDates,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      _selectedStartDate != null && _selectedEndDate != null
                          ? '${DateFormat('MMM dd').format(_selectedStartDate!)} - ${DateFormat('MMM dd, yyyy').format(_selectedEndDate!)}'
                          : 'Select dates',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  if (_selectedStartDate != null && _selectedEndDate != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Days: $days'),
                              Text(
                                'Total: PKR ${totalAmount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          if (_item!.deposit > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Deposit:'),
                                Text(
                                  'PKR ${_item!.deposit.toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _currentUser?.id != _item!.ownerId
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: _isCreatingBooking ? null : _requestBooking,
                  icon: _isCreatingBooking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(_isCreatingBooking ? 'Creating Booking...' : 'Request Booking'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

