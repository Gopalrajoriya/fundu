import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/buy/buy_screen.dart';
import '../../features/buy/product_detail_screen.dart';
import '../../features/sell/sell_screen.dart';
import '../../features/sell/sell_brand_screen.dart';
import '../../features/sell/sell_model_screen.dart';
import '../../features/sell/sell_schedule_screen.dart';
import '../../features/sell/sell_success_screen.dart';
import '../../features/repair/repair_screen.dart';
import '../../features/repair/repair_brand_screen.dart';
import '../../features/repair/repair_model_screen.dart';
import '../../features/repair/repair_schedule_screen.dart';
import '../../features/repair/repair_success_screen.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/cart/checkout_screen.dart';
import '../../features/cart/payment_screen.dart';
import '../../features/cart/order_success_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/info/about_screen.dart';
import '../../features/info/contact_screen.dart';
import '../../features/info/partner_screen.dart';
import '../../features/info/recycle_screen.dart';
import '../../features/info/articles_screen.dart';
import '../../features/info/spare_parts_screen.dart';
import '../../features/info/brand_screen.dart';
import '../../features/info/terms_screen.dart';
import '../../features/info/privacy_screen.dart';
import '../../features/info/refund_screen.dart';
import '../../features/search/search_screen.dart';
import '../widgets/main_scaffold.dart';

final rootNavKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authProvider.notifier);

  return GoRouter(
    navigatorKey: rootNavKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final isLoggedIn = ref.read(authProvider).state.isLoggedIn;
      final protected = ['/profile', '/checkout', '/payment', '/dashboard'];
      final isProtected = protected.any((p) => state.matchedLocation.startsWith(p));
      if (isProtected && !isLoggedIn) {
        return '/login?redirectTo=${Uri.encodeComponent(state.matchedLocation)}';
      }
      return null;
    },
    refreshListenable: authNotifier,
    routes: [
      // Splash
      GoRoute(
        path: '/splash',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const SplashScreen(),
      ),

      // Shell with bottom nav
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => MainScaffold(shell: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavKey,
            routes: [
              GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(routes: [
            GoRoute(path: '/buy', builder: (c, s) => const BuyScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/sell', builder: (c, s) => const SellScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/repair', builder: (c, s) => const RepairScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/cart', builder: (c, s) => const CartScreen()),
          ]),
        ],
      ),

      // Buy sub-screens
      GoRoute(
        path: '/product/:id',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => ProductDetailScreen(id: s.pathParameters['id']!),
      ),

      // Sell sub-screens
      GoRoute(
        path: '/sell/:brand',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => SellBrandScreen(brand: s.pathParameters['brand']!),
      ),
      GoRoute(
        path: '/sell/:brand/:model',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => SellModelScreen(
          brand: s.pathParameters['brand']!,
          model: s.pathParameters['model']!,
        ),
      ),
      GoRoute(
        path: '/sell-schedule',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) {
          final extra = s.extra as Map<String, dynamic>? ?? {};
          return SellScheduleScreen(sellData: extra);
        },
      ),
      GoRoute(
        path: '/sell-success',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) {
          final extra = s.extra as Map<String, dynamic>? ?? {};
          return SellSuccessScreen(data: extra);
        },
      ),

      // Repair sub-screens
      GoRoute(
        path: '/repair/:brand',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => RepairBrandScreen(brand: s.pathParameters['brand']!),
      ),
      GoRoute(
        path: '/repair/:brand/:model',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => RepairModelScreen(
          brand: s.pathParameters['brand']!,
          model: s.pathParameters['model']!,
        ),
      ),
      GoRoute(
        path: '/repair-schedule',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) {
          final extra = s.extra as Map<String, dynamic>? ?? {};
          return RepairScheduleScreen(repairData: extra);
        },
      ),
      GoRoute(
        path: '/repair-success',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) {
          final extra = s.extra as Map<String, dynamic>? ?? {};
          return RepairSuccessScreen(data: extra);
        },
      ),

      // Cart sub-screens
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/payment',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const PaymentScreen(),
      ),
      GoRoute(
        path: '/order-success',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) {
          final extra = s.extra as Map<String, dynamic>? ?? {};
          return OrderSuccessScreen(data: extra);
        },
      ),

      // Auth
      GoRoute(
        path: '/login',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => LoginScreen(
          redirectTo: s.uri.queryParameters['redirectTo'],
        ),
      ),
      GoRoute(
        path: '/register',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const RegisterScreen(),
      ),

      // Dashboard & Profile
      GoRoute(
        path: '/dashboard',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const ProfileScreen(),
      ),

      // Info screens
      GoRoute(path: '/about', parentNavigatorKey: rootNavKey, builder: (c, s) => const AboutScreen()),
      GoRoute(path: '/contact', parentNavigatorKey: rootNavKey, builder: (c, s) => const ContactScreen()),
      GoRoute(path: '/partner', parentNavigatorKey: rootNavKey, builder: (c, s) => const PartnerScreen()),
      GoRoute(path: '/recycle', parentNavigatorKey: rootNavKey, builder: (c, s) => const RecycleScreen()),
      GoRoute(path: '/articles', parentNavigatorKey: rootNavKey, builder: (c, s) => const ArticlesScreen()),
      GoRoute(path: '/spare-parts', parentNavigatorKey: rootNavKey, builder: (c, s) => const SparePartsScreen()),
      GoRoute(path: '/terms', parentNavigatorKey: rootNavKey, builder: (c, s) => const TermsScreen()),
      GoRoute(path: '/privacy', parentNavigatorKey: rootNavKey, builder: (c, s) => const PrivacyScreen()),
      GoRoute(path: '/refund-policy', parentNavigatorKey: rootNavKey, builder: (c, s) => const RefundScreen()),
      GoRoute(
        path: '/brand/:brand',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => BrandScreen(brand: s.pathParameters['brand']!),
      ),

      // Search
      GoRoute(
        path: '/search',
        parentNavigatorKey: rootNavKey,
        builder: (c, s) => const SearchScreen(),
      ),
    ],
  );
});
