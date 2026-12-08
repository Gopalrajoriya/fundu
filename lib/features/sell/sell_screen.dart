import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';

const _sellBrands = [
  'Apple', 'Samsung', 'OnePlus', 'Xiaomi',
  'Realme', 'Vivo', 'Oppo', 'Nothing',
  'Tecno', 'Itel', 'Motorola', 'Google',
  'Poco', 'iQOO', 'Infinix',
];

class SellScreen extends StatelessWidget {
  const SellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: FD.violet,
            foregroundColor: Colors.white,
            title: const Text('Sell Your Phone'),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [FD.bgCard, FD.violet],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Get the Best Price', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 6),
                      Text('Free doorstep pickup · Instant payment', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _HeroBadge('🏠', 'Free Pickup'),
                          const SizedBox(width: 8),
                          _HeroBadge('⚡', 'Instant Quote'),
                          const SizedBox(width: 8),
                          _HeroBadge('💰', 'Fast Payment'),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Brand selection
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select Your Brand', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading)),
                      const SizedBox(height: 4),
                      const Text('Choose the brand of your device', style: TextStyle(fontSize: 13, color: FD.secondaryText)),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.1,
                        children: _sellBrands.map((brand) => _BrandCard(
                          name: brand,
                          onTap: () => context.push('/sell/${Uri.encodeComponent(brand)}'),
                        )).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // How it works
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('How it works', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading)),
                      const SizedBox(height: 12),
                      _StepCard('1', 'Get Instant Quote', 'Select your phone and get the best price instantly'),
                      _StepCard('2', 'Schedule Pickup', 'Book a free doorstep pickup at your convenience'),
                      _StepCard('3', 'Get Paid', 'Receive instant payment after inspection'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  final String icon;
  final String label;
  const _HeroBadge(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _BrandCard extends StatelessWidget {
  final String name;
  final VoidCallback onTap;
  const _BrandCard({required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: FD.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FD.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo — exact same as website
            BrandLogo(brand: name, size: 48),
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: FD.heading,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String step;
  final String title;
  final String desc;
  const _StepCard(this.step, this.title, this.desc);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: FD.primary, borderRadius: BorderRadius.circular(18)),
            child: Center(child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: FD.heading)),
                Text(desc, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
