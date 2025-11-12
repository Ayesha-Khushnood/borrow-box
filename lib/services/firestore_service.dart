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
    Query query = _firestore
        .collection(AppConstants.itemsCollection)
        .where('status', isEqualTo: 'approved')
        .where('isAvailable', isEqualTo: true);

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    if (minPrice != null) {
      query = query.where('pricePerDay', isGreaterThanOrEqualTo: minPrice);
    }

    if (maxPrice != null) {
      query = query.where('pricePerDay', isLessThanOrEqualTo: maxPrice);
    }

    if (sortBy == 'distance' && userLat != null && userLon != null) {
      // Note: Firestore doesn't support distance sorting natively
      // This would need to be done client-side or using GeoFirestore
      query = query.orderBy('createdAt', descending: true);
    } else if (sortBy == 'rating') {
      query = query.orderBy('rating', descending: true);
    } else {
      query = query.orderBy('createdAt', descending: true);
    }

    return query.snapshots().map((snapshot) {
      var items = snapshot.docs
          .map((doc) => ItemModel.fromFirestore(doc))
          .toList();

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

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BookingModel.fromFirestore(doc))
            .toList());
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
    return _firestore
        .collection(AppConstants.messagesCollection)
        .where('bookingId', isEqualTo: bookingId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromFirestore(doc))
            .toList());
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

