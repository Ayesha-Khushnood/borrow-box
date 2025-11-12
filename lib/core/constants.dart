class AppConstants {
  // Collections
  static const String usersCollection = 'users';
  static const String itemsCollection = 'items';
  static const String bookingsCollection = 'bookings';
  static const String reviewsCollection = 'reviews';
  static const String messagesCollection = 'messages';
  static const String walletTransactionsCollection = 'wallet_transactions';
  static const String disputesCollection = 'disputes';
  static const String auditLogsCollection = 'audit_logs';
  static const String notificationsCollection = 'notifications';

  // Storage paths
  static const String profileImagesPath = 'profile_images';
  static const String itemImagesPath = 'item_images';
  static const String kycImagesPath = 'kyc_images';
  static const String chatImagesPath = 'chat_images';

  // Categories
  static const List<String> categories = [
    'Electronics',
    'Tools',
    'Sports & Fitness',
    'Books',
    'Clothing',
    'Furniture',
    'Vehicles',
    'Appliances',
    'Musical Instruments',
    'Gaming',
    'Outdoor & Camping',
    'Other',
  ];

  // Cities (example - can be expanded)
  static const List<String> cities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Hyderabad',
    'Peshawar',
    'Quetta',
    'Sialkot',
  ];

  // Payment
  static const double minTopUpAmount = 100.0;
  static const double maxTopUpAmount = 50000.0;
  static const double lateFeePerHour = 50.0;
  static const double lateFeePerDay = 500.0;

  // Booking
  static const int maxAdvanceBookingDays = 90;
  static const int cancellationWindowMinutes = 5;

  // Pagination
  static const int itemsPerPage = 20;
  static const int messagesPerPage = 50;

  // Admin Credentials
  static const String adminEmail = 'admin@borrowbox.com';
  static const String adminPassword = 'Admin@123';
  static const String adminDisplayName = 'Admin';
}

