import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/item/item_detail_screen.dart';
import '../screens/item/create_item_screen.dart';
import '../screens/booking/booking_detail_screen.dart';
import '../screens/booking/bookings_list_screen.dart';
import '../screens/wallet/wallet_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/user_approval_screen.dart';
import '../screens/admin/item_moderation_screen.dart';
import '../screens/admin/booking_oversight_screen.dart';
import '../screens/admin/disputes_screen.dart';
import '../screens/admin/wallet_controls_screen.dart';
import '../screens/admin/reviews_moderation_screen.dart';
import '../screens/admin/analytics_screen.dart';
import '../screens/splash/splash_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final user = FirebaseAuth.instance.currentUser;
      final isAdminRoute = state.matchedLocation.startsWith('/admin');
      
      // If accessing admin routes without being logged in, redirect to login
      if (isAdminRoute && user == null) {
        return '/login';
      }
      
      return null; // No redirect needed
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/item/:id',
        builder: (context, state) {
          final itemId = state.pathParameters['id']!;
          return ItemDetailScreen(itemId: itemId);
        },
      ),
      GoRoute(
        path: '/create-item',
        builder: (context, state) => const CreateItemScreen(),
      ),
      GoRoute(
        path: '/booking/:id',
        builder: (context, state) {
          final bookingId = state.pathParameters['id']!;
          return BookingDetailScreen(bookingId: bookingId);
        },
      ),
      GoRoute(
        path: '/bookings',
        builder: (context, state) => const BookingsListScreen(),
      ),
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/chat/:bookingId',
        builder: (context, state) {
          final bookingId = state.pathParameters['bookingId']!;
          return ChatScreen(bookingId: bookingId);
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      // Admin routes
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/user-approval',
        builder: (context, state) => const UserApprovalScreen(),
      ),
      GoRoute(
        path: '/admin/item-moderation',
        builder: (context, state) => const ItemModerationScreen(),
      ),
      GoRoute(
        path: '/admin/booking-oversight',
        builder: (context, state) => const BookingOversightScreen(),
      ),
      GoRoute(
        path: '/admin/disputes',
        builder: (context, state) => const DisputesScreen(),
      ),
      GoRoute(
        path: '/admin/wallet-controls',
        builder: (context, state) => const WalletControlsScreen(),
      ),
      GoRoute(
        path: '/admin/reviews-moderation',
        builder: (context, state) => const ReviewsModerationScreen(),
      ),
      GoRoute(
        path: '/admin/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
    ],
  );
}

