import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  user,
  admin,
  moderator,
  support,
  finance,
  readOnly,
}

enum UserStatus {
  pending,
  approved,
  rejected,
  resubmission,
}

enum KYCStatus {
  pending,
  approved,
  rejected,
}

class UserModel {
  final String id;
  final String email;
  final String? displayName;
  final String? phoneNumber;
  final String? profileImageUrl;
  final UserRole role;
  final UserStatus status;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final String? city;
  final String? area;
  final List<String> favoriteCategories;
  final KYCInfo? kycInfo;
  final double walletBalance;
  final double totalEarned;
  final double totalSpent;
  final double rating;
  final int totalRatings;

  UserModel({
    required this.id,
    required this.email,
    this.displayName,
    this.phoneNumber,
    this.profileImageUrl,
    this.role = UserRole.user,
    this.status = UserStatus.pending,
    required this.createdAt,
    this.approvedAt,
    this.rejectionReason,
    this.city,
    this.area,
    this.favoriteCategories = const [],
    this.kycInfo,
    this.walletBalance = 0.0,
    this.totalEarned = 0.0,
    this.totalSpent = 0.0,
    this.rating = 0.0,
    this.totalRatings = 0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'],
      phoneNumber: data['phoneNumber'],
      profileImageUrl: data['profileImageUrl'],
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == data['role'],
        orElse: () => UserRole.user,
      ),
      status: UserStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => UserStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
      rejectionReason: data['rejectionReason'],
      city: data['city'],
      area: data['area'],
      favoriteCategories: List<String>.from(data['favoriteCategories'] ?? []),
      kycInfo: data['kycInfo'] != null
          ? KYCInfo.fromMap(data['kycInfo'] as Map<String, dynamic>)
          : null,
      walletBalance: (data['walletBalance'] ?? 0.0).toDouble(),
      totalEarned: (data['totalEarned'] ?? 0.0).toDouble(),
      totalSpent: (data['totalSpent'] ?? 0.0).toDouble(),
      rating: (data['rating'] ?? 0.0).toDouble(),
      totalRatings: data['totalRatings'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'role': role.toString().split('.').last,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'rejectionReason': rejectionReason,
      'city': city,
      'area': area,
      'favoriteCategories': favoriteCategories,
      'kycInfo': kycInfo?.toMap(),
      'walletBalance': walletBalance,
      'totalEarned': totalEarned,
      'totalSpent': totalSpent,
      'rating': rating,
      'totalRatings': totalRatings,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? phoneNumber,
    String? profileImageUrl,
    UserRole? role,
    UserStatus? status,
    DateTime? createdAt,
    DateTime? approvedAt,
    String? rejectionReason,
    String? city,
    String? area,
    List<String>? favoriteCategories,
    KYCInfo? kycInfo,
    double? walletBalance,
    double? totalEarned,
    double? totalSpent,
    double? rating,
    int? totalRatings,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      city: city ?? this.city,
      area: area ?? this.area,
      favoriteCategories: favoriteCategories ?? this.favoriteCategories,
      kycInfo: kycInfo ?? this.kycInfo,
      walletBalance: walletBalance ?? this.walletBalance,
      totalEarned: totalEarned ?? this.totalEarned,
      totalSpent: totalSpent ?? this.totalSpent,
      rating: rating ?? this.rating,
      totalRatings: totalRatings ?? this.totalRatings,
    );
  }
}

class KYCInfo {
  final String? cnicNumber;
  final String? cnicFrontImageUrl;
  final String? cnicBackImageUrl;
  final KYCStatus status;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;
  final String? rejectionReason;

  KYCInfo({
    this.cnicNumber,
    this.cnicFrontImageUrl,
    this.cnicBackImageUrl,
    this.status = KYCStatus.pending,
    this.submittedAt,
    this.verifiedAt,
    this.rejectionReason,
  });

  factory KYCInfo.fromMap(Map<String, dynamic> map) {
    return KYCInfo(
      cnicNumber: map['cnicNumber'],
      cnicFrontImageUrl: map['cnicFrontImageUrl'],
      cnicBackImageUrl: map['cnicBackImageUrl'],
      status: KYCStatus.values.firstWhere(
        (e) => e.toString().split('.').last == map['status'],
        orElse: () => KYCStatus.pending,
      ),
      submittedAt: (map['submittedAt'] as Timestamp?)?.toDate(),
      verifiedAt: (map['verifiedAt'] as Timestamp?)?.toDate(),
      rejectionReason: map['rejectionReason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cnicNumber': cnicNumber,
      'cnicFrontImageUrl': cnicFrontImageUrl,
      'cnicBackImageUrl': cnicBackImageUrl,
      'status': status.toString().split('.').last,
      'submittedAt': submittedAt != null ? Timestamp.fromDate(submittedAt!) : null,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'rejectionReason': rejectionReason,
    };
  }

  String get maskedCnic {
    if (cnicNumber == null || cnicNumber!.length < 4) return '****';
    return '****-****-${cnicNumber!.substring(cnicNumber!.length - 4)}';
  }
}

