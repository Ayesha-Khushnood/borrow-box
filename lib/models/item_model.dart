import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';

enum ItemStatus {
  pending,
  approved,
  rejected,
  active,
  inactive,
}

class ItemModel {
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final List<String> imageUrls;
  final double pricePerDay;
  final double creditRate;
  final double deposit;
  final List<String> rules;
  final ItemStatus status;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final double latitude;
  final double longitude;
  final String? address;
  final AvailabilitySchedule availability;
  final double rating;
  final int totalRatings;
  final int totalBookings;
  final bool isAvailable;
  final String? moderationNotes;

  ItemModel({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.category,
    this.imageUrls = const [],
    required this.pricePerDay,
    required this.creditRate,
    this.deposit = 0.0,
    this.rules = const [],
    this.status = ItemStatus.pending,
    required this.createdAt,
    this.approvedAt,
    this.rejectionReason,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.availability,
    this.rating = 0.0,
    this.totalRatings = 0,
    this.totalBookings = 0,
    this.isAvailable = true,
    this.moderationNotes,
  });

  factory ItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ItemModel(
      id: doc.id,
      ownerId: data['ownerId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      pricePerDay: (data['pricePerDay'] ?? 0.0).toDouble(),
      creditRate: (data['creditRate'] ?? 0.0).toDouble(),
      deposit: (data['deposit'] ?? 0.0).toDouble(),
      rules: List<String>.from(data['rules'] ?? []),
      status: ItemStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => ItemStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
      rejectionReason: data['rejectionReason'],
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      address: data['address'],
      availability: AvailabilitySchedule.fromMap(
        data['availability'] as Map<String, dynamic>? ?? {},
      ),
      rating: (data['rating'] ?? 0.0).toDouble(),
      totalRatings: data['totalRatings'] ?? 0,
      totalBookings: data['totalBookings'] ?? 0,
      isAvailable: data['isAvailable'] ?? true,
      moderationNotes: data['moderationNotes'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'title': title,
      'description': description,
      'category': category,
      'imageUrls': imageUrls,
      'pricePerDay': pricePerDay,
      'creditRate': creditRate,
      'deposit': deposit,
      'rules': rules,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'rejectionReason': rejectionReason,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'availability': availability.toMap(),
      'rating': rating,
      'totalRatings': totalRatings,
      'totalBookings': totalBookings,
      'isAvailable': isAvailable,
      'moderationNotes': moderationNotes,
    };
  }

  double calculateDistance(double userLat, double userLon) {
    // Haversine formula for distance calculation
    const double earthRadius = 6371; // km
    final double dLat = _toRadians(latitude - userLat);
    final double dLon = _toRadians(longitude - userLon);
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(userLat)) *
            math.cos(_toRadians(latitude)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * (math.pi / 180);
}

class AvailabilitySchedule {
  final Map<int, List<TimeSlot>> weeklySchedule; // 0 = Sunday, 6 = Saturday
  final List<DateTime> blockedDates;
  final int advanceBookingDays;

  AvailabilitySchedule({
    this.weeklySchedule = const {},
    this.blockedDates = const [],
    this.advanceBookingDays = 30,
  });

  factory AvailabilitySchedule.fromMap(Map<String, dynamic> map) {
    final schedule = <int, List<TimeSlot>>{};
    if (map['weeklySchedule'] != null) {
      (map['weeklySchedule'] as Map).forEach((key, value) {
        schedule[int.parse(key.toString())] = (value as List)
            .map((e) => TimeSlot.fromMap(e as Map<String, dynamic>))
            .toList();
      });
    }

    return AvailabilitySchedule(
      weeklySchedule: schedule,
      blockedDates: (map['blockedDates'] as List?)
              ?.map((e) => (e as Timestamp).toDate())
              .toList() ??
          [],
      advanceBookingDays: map['advanceBookingDays'] ?? 30,
    );
  }

  Map<String, dynamic> toMap() {
    final scheduleMap = <String, dynamic>{};
    weeklySchedule.forEach((key, value) {
      scheduleMap[key.toString()] = value.map((e) => e.toMap()).toList();
    });

    return {
      'weeklySchedule': scheduleMap,
      'blockedDates': blockedDates.map((e) => Timestamp.fromDate(e)).toList(),
      'advanceBookingDays': advanceBookingDays,
    };
  }

  bool isAvailable(DateTime date, TimeSlot? timeSlot) {
    if (blockedDates.any((d) =>
        d.year == date.year && d.month == date.month && d.day == date.day)) {
      return false;
    }

    final dayOfWeek = date.weekday % 7;
    final slots = weeklySchedule[dayOfWeek] ?? [];
    if (slots.isEmpty) return false;

    if (timeSlot == null) return true;
    return slots.any((s) => s.start == timeSlot.start && s.end == timeSlot.end);
  }
}

class TimeSlot {
  final String start; // HH:mm format
  final String end; // HH:mm format

  TimeSlot({required this.start, required this.end});

  factory TimeSlot.fromMap(Map<String, dynamic> map) {
    return TimeSlot(
      start: map['start'] ?? '',
      end: map['end'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'start': start,
      'end': end,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimeSlot && start == other.start && end == other.end;

  @override
  int get hashCode => start.hashCode ^ end.hashCode;
}

