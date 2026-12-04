import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;
  bool _showSkip = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _ctrl.forward();
    _init();

    // Show skip button after 8 seconds
    Future.delayed(const Duration(seconds: 8), () {
      if (mounted) setState(() => _showSkip = true);
    });
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 600));
    try {
      // Ping backend
      await API.instance.select('products', columns: 'id', limit: 1);
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) context.go('/');
  }

  void _skip() {
    if (mounted) context.go('/');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.violet,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [FD.bgCard, FD.violet, FD.textPrimary],
              ),
            ),
          ),

          // Content
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo icon — actual logo image
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    // Brand name — text only, no second logo
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text('F', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFFFF2D87))),
                        Text('u', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFFFF9500))),
                        Text('n', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF34C759))),
                        Text('d', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF007AFF))),
                        Text('u', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF8B5CF6))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sell · Buy · Repair',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white.withOpacity(0.75),
                        letterSpacing: 2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 48),
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Skip button
          if (_showSkip)
            Positioned(
              top: 48,
              right: 20,
              child: TextButton(
                onPressed: _skip,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Skip →'),
              ),
            ),

          // Bottom tagline
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Text(
              'India\'s Trusted Phone Marketplace',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
