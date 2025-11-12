# BorrowBox - Lending & Borrowing Marketplace Mobile App

A comprehensive Flutter-based mobile application that enables users to lend and borrow items within their community. The app facilitates the complete lending lifecycle from item discovery to booking completion, with integrated payment systems, messaging, and admin controls.

## 📱 Project Overview

BorrowBox is a peer-to-peer lending platform where users can:
- **List items** they want to lend (tools, electronics, books, etc.)
- **Discover and borrow** items from nearby users
- **Manage bookings** with a complete status workflow
- **Handle payments** through an integrated wallet system
- **Communicate** via in-app messaging per booking
- **Rate and review** transactions

The app includes a comprehensive admin panel for user management, content moderation, dispute resolution, and financial oversight.

## ✨ Features Implemented

### 1. Authentication & User Management
- **Email/Password Authentication** with Firebase Auth
- **User Signup** with KYC (Know Your Customer) verification
  - CNIC number or image upload (front/back)
  - Admin approval workflow
  - Status tracking (Pending → Approved/Rejected)
- **Password Reset** functionality
- **Onboarding Flow** for new users
  - City and area selection
  - Favorite categories selection
  - Location-based recommendations

### 2. Home & Discovery
- **Item Feed** with real-time updates
- **Advanced Search** with text-based queries
- **Filtering System**:
  - By category
  - By distance range (5km, 10km, 25km, 50km)
  - By price range (min/max)
  - Sort by distance or rating
- **Map View** (placeholder for future implementation)
- **Item Cards** displaying:
  - Item images
  - Title and category
  - Distance from user
  - Price per day and credit rate
  - Owner rating

### 3. Item Management
- **Item Detail Screen**:
  - Image gallery with swipe navigation
  - Full description and rules
  - Owner profile and rating
  - Availability calendar picker
  - Price breakdown (daily rate, deposit, total)
  - Booking request functionality
- **Create Item Screen**:
  - Multiple image upload
  - Category selection
  - Pricing setup (daily rate, credit rate, deposit)
  - Location selection (auto-detect or manual)
  - Rules and guidelines
  - Availability schedule setup

### 4. Booking System
- **Complete Booking Lifecycle**:
  - **Requested**: Borrower requests booking
  - **Accepted/Declined**: Owner responds with optional reason
  - **PickedUp**: Item handed over, timer starts
  - **Returned**: Item returned, late fees calculated
  - **Completed**: Booking closed, reviews enabled
  - **Cancelled**: With 5-minute cancellation window
- **Booking List Screen**:
  - Separate tabs for "As Borrower" and "As Owner"
  - Grouped by status (Pending, Active, Completed, Other)
  - Overdue indicators
  - Quick access to booking details
- **Booking Detail Screen**:
  - Full booking information
  - Status tracking with visual indicators
  - Action buttons based on user role and status
  - Late fee calculation and display
  - Direct chat access

### 5. Wallet & Payment System
- **Wallet Dashboard**:
  - Current balance display
  - Total earned and spent statistics
  - Transaction history with filtering
- **Top-Up Options**:
  - Online payment (Stripe integration ready)
  - Cash top-up (admin verification)
  - Minimum/maximum limits
- **Automatic Transactions**:
  - Payment deduction on pickup
  - Earnings credit to owner
  - Late fee deductions
  - Refunds for declined bookings
- **Transaction History**:
  - Detailed transaction log
  - Balance before/after tracking
  - Transaction types (credit, debit, top-up, earnings, etc.)

### 6. Messaging System
- **Per-Booking Chat**:
  - One-to-one messaging tied to each booking
  - Real-time message updates
  - Read/unread status
  - Timestamp display
  - Date separators
- **User Context**:
  - Displays other party's profile
  - Rating information
  - Booking context

### 7. Profile Management
- **User Profile**:
  - Profile picture
  - Display name and email
  - Location information
  - Rating and review count
  - Wallet balance quick access
- **Quick Actions**:
  - View bookings
  - Manage listed items
  - View reviews
  - Settings and help
  - Sign out

### 8. Admin Panel
- **Admin Dashboard**:
  - Overview cards with pending counts
  - Quick access to all admin functions
  - Real-time statistics
- **User Approval**:
  - View pending signups
  - KYC verification (CNIC images)
  - Approve/Reject with reasons
  - Request resubmission
- **Item Moderation**:
  - Review pending items
  - Approve/Reject listings
  - Add moderation notes
- **Booking Oversight**:
  - View locked bookings
  - Handle disputes
  - Override booking status
- **Dispute Management**:
  - View all disputes
  - Status tracking
  - Assignment to staff
  - Resolution workflow
- **Wallet Controls**:
  - View all transactions
  - Credit/Debit adjustments
  - Admin transaction history
  - CSV export capability (ready)
- **Reviews Moderation**:
  - View reported reviews
  - Hide/Restore reviews
  - Track user strikes
- **Analytics Dashboard**:
  - Pending signups count
  - Items awaiting moderation
  - Active bookings
  - Dispute rate
  - Daily/Weekly/Monthly reports (ready)

### 9. Notifications
- **In-App Notifications**:
  - Booking requests
  - Accept/Decline notifications
  - New messages
  - Return reminders
  - Booking status updates
- **Firebase Cloud Messaging** integration ready
- **Notification History** with read/unread status

### 10. Reviews & Ratings
- **Rating System**:
  - 1-5 star ratings
  - Text comments
  - Rating for items, owners, and borrowers
- **Review Display**:
  - Average ratings
  - Review count
  - Individual reviews
- **Moderation**:
  - Report functionality
  - Admin review and action

## 🏗️ Architecture

### Project Structure
```
lib/
├── core/
│   ├── constants.dart          # App-wide constants
│   └── router.dart             # Navigation configuration
├── models/
│   ├── user_model.dart         # User data model with KYC
│   ├── item_model.dart         # Item listing model
│   ├── booking_model.dart      # Booking lifecycle model
│   ├── message_model.dart      # Chat message model
│   ├── review_model.dart       # Review and rating model
│   ├── wallet_transaction_model.dart  # Transaction model
│   ├── dispute_model.dart      # Dispute ticket model
│   └── audit_log_model.dart    # Admin action audit log
├── services/
│   ├── auth_service.dart       # Authentication & user management
│   ├── firestore_service.dart  # Database operations
│   ├── storage_service.dart    # File uploads (images)
│   ├── location_service.dart   # GPS & geocoding
│   ├── wallet_service.dart     # Payment & wallet operations
│   └── notification_service.dart  # Push notifications
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   ├── signup_screen.dart
│   │   └── forgot_password_screen.dart
│   ├── onboarding/
│   │   └── onboarding_screen.dart
│   ├── home/
│   │   └── home_screen.dart
│   ├── item/
│   │   ├── item_detail_screen.dart
│   │   └── create_item_screen.dart
│   ├── booking/
│   │   ├── bookings_list_screen.dart
│   │   └── booking_detail_screen.dart
│   ├── wallet/
│   │   └── wallet_screen.dart
│   ├── chat/
│   │   └── chat_screen.dart
│   ├── profile/
│   │   └── profile_screen.dart
│   ├── admin/
│   │   ├── admin_dashboard_screen.dart
│   │   ├── user_approval_screen.dart
│   │   ├── item_moderation_screen.dart
│   │   ├── booking_oversight_screen.dart
│   │   ├── disputes_screen.dart
│   │   ├── wallet_controls_screen.dart
│   │   ├── reviews_moderation_screen.dart
│   │   └── analytics_screen.dart
│   └── splash/
│       └── splash_screen.dart
└── main.dart                   # App entry point
```

### State Management
- **Riverpod** for state management (configured)
- **StreamBuilder** for real-time data updates
- **Provider** pattern for service injection

### Navigation
- **GoRouter** for declarative routing
- Deep linking support
- Route guards for authentication

### Data Layer
- **Firebase Firestore** for database
- **Firebase Storage** for file uploads
- **Firebase Auth** for authentication
- **Firebase Cloud Messaging** for push notifications

## 🛠️ Technologies Used

### Core Framework
- **Flutter** 3.9.0+
- **Dart** SDK

### Backend Services
- **Firebase Core** - Firebase initialization
- **Firebase Auth** - User authentication
- **Cloud Firestore** - NoSQL database
- **Firebase Storage** - File storage
- **Firebase Messaging** - Push notifications
- **Firebase Analytics** - Usage analytics
- **Firebase Remote Config** - Feature flags

### State Management & Navigation
- **Riverpod** - State management
- **GoRouter** - Navigation routing
- **Provider** - Dependency injection

### UI Components
- **Material Design 3** - Modern UI components
- **Cached Network Image** - Image caching
- **Image Picker** - Photo selection
- **Image Cropper** - Image editing

### Location Services
- **Geolocator** - GPS location
- **Geocoding** - Address conversion
- **Flutter Map** - Map display (OpenStreetMap)

### Payments
- **Flutter Stripe** - Payment processing
- **HTTP** - API calls

### Utilities
- **Shared Preferences** - Local storage
- **Hive** - Local database
- **Path Provider** - File system access
- **Intl** - Internationalization
- **UUID** - Unique identifiers
- **Timeago** - Relative time formatting
- **Connectivity Plus** - Network status
- **Permission Handler** - Runtime permissions
- **PDF** - PDF generation
- **Printing** - Print functionality
- **File Picker** - File selection
- **Share Plus** - Share functionality
- **URL Launcher** - External links

## 🚀 Setup Instructions

### Prerequisites
1. **Flutter SDK** (3.9.0 or higher)
   ```bash
   flutter --version
   ```
2. **Firebase Project** set up with:
   - Authentication enabled (Email/Password)
   - Firestore Database created
   - Storage bucket configured
   - Cloud Messaging enabled

### Installation Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd mobile_competition
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Configuration**
   - Add `google-services.json` to `android/app/`
   - Add `GoogleService-Info.plist` to `ios/Runner/`
   - Ensure Firebase is initialized in `main.dart`
   - **Deploy Firestore Indexes** (IMPORTANT):
     ```bash
     firebase deploy --only firestore:indexes
     ```
     Or manually create indexes in Firebase Console using the links provided in error messages.
     The `firestore.indexes.json` file contains all required composite indexes.

4. **Run the app**
   ```bash
   flutter run
   ```

### Build for Production

**Android:**
```bash
flutter build apk --release
# or
flutter build appbundle --release
```

**iOS:**
```bash
flutter build ios --release
```

## 📋 Key Features Breakdown

### Booking Workflow
1. **Request**: Borrower selects dates and requests booking
2. **Review**: Owner sees request with item details
3. **Decision**: Owner accepts or declines (with reason)
4. **Payment**: On acceptance, payment is held
5. **Pickup**: Both parties mark as picked up, payment processes
6. **Return**: Borrower returns item, owner marks as returned
7. **Completion**: Both parties leave reviews, booking closes

### Wallet System
- **Credits**: Internal currency system
- **Earnings**: Owners earn credits when items are borrowed
- **Spending**: Borrowers spend credits to borrow items
- **Top-Up**: Users can add funds via online payment or cash
- **Transactions**: Complete audit trail of all financial activities

### Admin Features
- **RBAC**: Role-Based Access Control (Admin, Moderator, Support, Finance, ReadOnly)
- **Audit Logs**: Complete tracking of all admin actions
- **KYC Verification**: Identity verification with CNIC images
- **Content Moderation**: Approve/reject items and reviews
- **Dispute Resolution**: Handle conflicts between users
- **Financial Controls**: Adjust wallets, view transactions, export reports

## 🔐 Security Features

- **KYC Verification**: Identity verification required for signup
- **Admin Approval**: All new users require admin approval
- **Content Moderation**: All items reviewed before going live
- **Audit Logging**: All admin actions are logged
- **Role-Based Access**: Different permissions for different admin roles
- **Secure Payments**: Stripe integration for secure transactions
- **Data Validation**: Client and server-side validation

## 📱 User Roles

1. **Regular User**: Can list items, borrow items, manage bookings
2. **Admin**: Full access to all admin features
3. **Moderator**: Content and review moderation
4. **Support**: Handle disputes and user issues
5. **Finance**: Wallet adjustments and financial oversight
6. **ReadOnly**: View-only access to admin features

## 🎨 UI/UX Features

- **Material Design 3**: Modern, clean interface
- **Responsive Design**: Works on various screen sizes
- **Dark Mode Ready**: Theme system in place
- **Smooth Animations**: Transitions and feedback
- **Loading States**: Proper loading indicators
- **Error Handling**: User-friendly error messages
- **Offline Support**: Caching ready (Hive/SharedPreferences)

## 🔄 Future Enhancements

### Planned Features
1. **Offline Mode**: Full offline support with sync
2. **Push Notifications**: Real-time push notifications
3. **Map Integration**: Full map view with item locations
4. **Advanced Search**: More search filters and options
5. **Wishlist**: Save items for later
6. **Social Features**: Share items, follow users
7. **Analytics**: User analytics and insights
8. **Multi-language**: Internationalization support
9. **Video Support**: Video uploads for items
10. **QR Codes**: QR code for quick item sharing

### Technical Improvements
- Unit and widget tests
- Integration tests
- Performance optimization
- Code documentation
- API documentation
- CI/CD pipeline

## 📝 Code Quality

- **Linting**: Flutter lints configured
- **Error Handling**: Comprehensive error handling
- **Code Organization**: Clean architecture principles
- **Type Safety**: Strong typing throughout
- **Null Safety**: Full null safety compliance

## 🤝 Contributing

This is a competition project. For contributions:
1. Follow Flutter style guidelines
2. Write meaningful commit messages
3. Test your changes thoroughly
4. Update documentation as needed

## 📄 License

[Specify your license here]

## 👥 Team

[Add team members/contributors]

## 📞 Support

For issues or questions, please contact [your contact information]

---

## 🎯 Project Status

✅ **Core Features**: Complete
✅ **Admin Panel**: Complete
✅ **Payment System**: Complete
✅ **Messaging**: Complete
⏳ **Offline Support**: Ready for implementation
⏳ **Push Notifications**: Backend ready, UI pending
⏳ **Map Integration**: Placeholder ready

**Last Updated**: [Current Date]

---

*Built with ❤️ using Flutter*
