import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/item_model.dart';
import '../models/booking_model.dart';
import '../models/review_model.dart';
import '../models/message_model.dart';
import '../core/constants.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Items
  Stream<List<ItemModel>> getItemsStream({
    String? category,
    double? maxDistance,
    double? userLat,
    double? userLon,
    double? minPrice,
    double? maxPrice,
    String? sortBy,
  }) {
    // Start with base query - only filter by status first to avoid index requirement
    Query query = _firestore
        .collection(AppConstants.itemsCollection)
        .where('status', isEqualTo: 'approved');

    // Note: Adding multiple where clauses with orderBy requires composite indexes
    // For now, we'll filter isAvailable client-side to avoid index requirement
    // In production, create the composite index as shown in error messages

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    if (minPrice != null) {
      query = query.where('pricePerDay', isGreaterThanOrEqualTo: minPrice);
    }

    if (maxPrice != null) {
      query = query.where('pricePerDay', isLessThanOrEqualTo: maxPrice);
    }

    // Only order by createdAt if we don't have other filters that require indexes
    // For now, we'll sort client-side to avoid index requirements
    // query = query.orderBy('createdAt', descending: true);

    return query.snapshots().map((snapshot) {
      var items = snapshot.docs
          .map((doc) => ItemModel.fromFirestore(doc))
          .toList();

      // Filter by isAvailable client-side (to avoid index requirement)
      items = items.where((item) => item.isAvailable).toList();

      // Filter by distance if needed
      if (maxDistance != null && userLat != null && userLon != null) {
        final maxDist = maxDistance;
        items = items.where((item) {
          final distance = item.calculateDistance(userLat, userLon);
          return distance <= maxDist;
        }).toList();
      }

      // Sort by distance if needed
      if (sortBy == 'distance' && userLat != null && userLon != null) {
        items.sort((a, b) {
          final distA = a.calculateDistance(userLat, userLon);
          final distB = b.calculateDistance(userLat, userLon);
          return distA.compareTo(distB);
        });
      } else if (sortBy == 'rating') {
        items.sort((a, b) => b.rating.compareTo(a.rating));
      } else {
        // Sort by createdAt descending (client-side)
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }

      return items;
    });
  }

  Future<ItemModel?> getItem(String itemId) async {
    final doc = await _firestore
        .collection(AppConstants.itemsCollection)
        .doc(itemId)
        .get();
    if (doc.exists) {
      return ItemModel.fromFirestore(doc);
    }
    return null;
  }

  Future<String> createItem(ItemModel item) async {
    final docRef = await _firestore
        .collection(AppConstants.itemsCollection)
        .add(item.toFirestore());
    return docRef.id;
  }

  Future<void> updateItem(String itemId, Map<String, dynamic> data) async {
    await _firestore
        .collection(AppConstants.itemsCollection)
        .doc(itemId)
        .update(data);
  }

  // Bookings
  Stream<List<BookingModel>> getBookingsStream({
    required String userId,
    String? role, // 'borrower' or 'owner'
  }) {
    Query query = _firestore.collection(AppConstants.bookingsCollection);

    if (role == 'borrower') {
      query = query.where('borrowerId', isEqualTo: userId);
    } else if (role == 'owner') {
      query = query.where('ownerId', isEqualTo: userId);
    }

    // Note: orderBy with where requires composite index
    // For now, we'll sort client-side to avoid index requirement
    // In production, create the composite index as shown in error messages
    return query.snapshots().map((snapshot) {
      final bookings = snapshot.docs
          .map((doc) => BookingModel.fromFirestore(doc))
          .toList();
      // Sort by createdAt descending (client-side)
      bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return bookings;
    });
  }

  Future<BookingModel?> getBooking(String bookingId) async {
    final doc = await _firestore
        .collection(AppConstants.bookingsCollection)
        .doc(bookingId)
        .get();
    if (doc.exists) {
      return BookingModel.fromFirestore(doc);
    }
    return null;
  }

  Future<String> createBooking(BookingModel booking) async {
    final docRef = await _firestore
        .collection(AppConstants.bookingsCollection)
        .add(booking.toFirestore());
    return docRef.id;
  }

  Future<void> updateBooking(
      String bookingId, Map<String, dynamic> data) async {
    await _firestore
        .collection(AppConstants.bookingsCollection)
        .doc(bookingId)
        .update(data);
  }

  // Messages
  Stream<List<MessageModel>> getMessagesStream(String bookingId) {
    // Note: orderBy with where requires composite index
    // For now, we'll sort client-side to avoid index requirement
    // In production, create the composite index as shown in error messages
    return _firestore
        .collection(AppConstants.messagesCollection)
        .where('bookingId', isEqualTo: bookingId)
        .snapshots()
        .map((snapshot) {
          final messages = snapshot.docs
              .map((doc) => MessageModel.fromFirestore(doc))
              .toList();
          // Sort by timestamp ascending (client-side)
          messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          return messages;
        });
  }

  Future<String> sendMessage(MessageModel message) async {
    final docRef = await _firestore
        .collection(AppConstants.messagesCollection)
        .add(message.toFirestore());
    return docRef.id;
  }

  Future<void> markMessagesAsRead(String bookingId, String userId) async {
    final batch = _firestore.batch();
    final messages = await _firestore
        .collection(AppConstants.messagesCollection)
        .where('bookingId', isEqualTo: bookingId)
        .where('receiverId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in messages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  Future<int> getUnreadMessageCount(String bookingId, String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.messagesCollection)
        .where('bookingId', isEqualTo: bookingId)
        .where('receiverId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Reviews
  Stream<List<ReviewModel>> getReviewsStream({
    String? itemId,
    String? userId,
    ReviewType? type,
  }) {
    Query query = _firestore
        .collection(AppConstants.reviewsCollection)
        .where('status', isEqualTo: 'active');

    if (itemId != null) {
      query = query.where('itemId', isEqualTo: itemId);
    }

    if (userId != null) {
      query = query.where('revieweeId', isEqualTo: userId);
    }

    if (type != null) {
      query = query.where('type', isEqualTo: type.toString().split('.').last);
    }

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ReviewModel.fromFirestore(doc))
            .toList());
  }

  Future<String> createReview(ReviewModel review) async {
    final docRef = await _firestore
        .collection(AppConstants.reviewsCollection)
        .add(review.toFirestore());
    return docRef.id;
  }

  Future<void> updateReview(String reviewId, Map<String, dynamic> data) async {
    await _firestore
        .collection(AppConstants.reviewsCollection)
        .doc(reviewId)
        .update(data);
  }
}

