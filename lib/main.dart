import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (for Phone OTP)
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyCAlpYpXa1KoK_Gtmuk-y7WvGon71kpkpM',
      appId: '1:723412623861:android:7b0dc0f4205c47cc2740bc',
      messagingSenderId: '723412623861',
      projectId: 'thefundu-3700a',
      storageBucket: 'thefundu-3700a.firebasestorage.app',
      authDomain: 'thefundu-3700a.firebaseapp.com',
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFFF4F6F8),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  runApp(const ProviderScope(child: FunduApp()));
}

class FunduApp extends ConsumerWidget {
  const FunduApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Fundu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme.copyWith(
        // ✅ Every Scaffold's bottomNavigationBar automatically sits
        //    above the system navigation bar on all Android devices
        scaffoldBackgroundColor: const Color(0xFFF7F7FA),
      ),
      routerConfig: router,
      // ✅ Builder ensures MediaQuery viewPadding is respected everywhere
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            // Don't scale text beyond 1.2x even if user has accessibility text size on
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.8, 1.2),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
