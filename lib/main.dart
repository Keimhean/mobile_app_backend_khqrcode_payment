import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/models.dart';
import 'models/order.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_sync_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/wishlist_provider.dart';
import 'screens/admin_products_screen.dart';
import 'screens/address_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/home_screen.dart';
import 'screens/khqr_payment_screen.dart';
import 'screens/qr_scanner_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_menu_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/payment_history_screen.dart';
import 'screens/payment_success_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/search_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/wishlist_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KeimHeanStoreApp());
}

class KeimHeanStoreApp extends StatelessWidget {
  const KeimHeanStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CatalogSyncProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) => MaterialApp(
          title: 'KH Store',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeProvider.themeMode,
          home: const SplashScreen(),
          routes: {
            OnboardingScreen.routeName: (_) => const OnboardingScreen(),
            LoginScreen.routeName: (_) => const LoginScreen(),
            RegisterScreen.routeName: (_) => const RegisterScreen(),
            MainMenuScreen.routeName: (_) => const MainMenuScreen(),
            HomeScreen.routeName: (_) => const HomeScreen(),
            SearchScreen.routeName: (_) => const SearchScreen(),
            CartScreen.routeName: (_) => const CartScreen(),
            CheckoutScreen.routeName: (_) => const CheckoutScreen(),
            ProfileScreen.routeName: (_) => const ProfileScreen(),
            MyOrdersScreen.routeName: (_) => const MyOrdersScreen(),
            WishlistScreen.routeName: (_) => const WishlistScreen(),
            NotificationsScreen.routeName: (_) => const NotificationsScreen(),
            AdminProductsScreen.routeName: (_) => const AdminProductsScreen(),
            AddressScreen.routeName: (_) => const AddressScreen(),
            PaymentHistoryScreen.routeName: (_) => const PaymentHistoryScreen(),
            QrScannerScreen.routeName: (_) => const QrScannerScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name == ProductDetailScreen.routeName) {
              final args = settings.arguments;
              if (args is! Product) return null;
              return MaterialPageRoute(
                builder: (_) => ProductDetailScreen(product: args),
              );
            }

            if (settings.name == OrderDetailScreen.routeName) {
              final args = settings.arguments;
              if (args is! Order) return null;
              return MaterialPageRoute(
                builder: (_) => OrderDetailScreen(order: args),
              );
            }

            if (settings.name == KhqrPaymentScreen.routeName) {
              final args = settings.arguments as dynamic;
              if (args is! KhqrPaymentArgs) return null;
              return MaterialPageRoute(
                builder: (_) => KhqrPaymentScreen(args: args),
              );
            }

            if (settings.name == PaymentSuccessScreen.routeName) {
              final args = settings.arguments as dynamic;
              if (args is! PaymentSuccessArgs) return null;
              return MaterialPageRoute(
                builder: (_) => PaymentSuccessScreen(args: args),
              );
            }

            return null;
          },
        ),
      ),
    );
  }
}
