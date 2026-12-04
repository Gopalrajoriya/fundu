import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/constants/k.dart';

const _repairBrands = [
  'Apple', 'Samsung', 'OnePlus', 'Xiaomi',
  'Vivo', 'Oppo', 'Realme', 'Nothing',
  'Google', 'Motorola',
];

class RepairScreen extends StatelessWidget {
  const RepairScreen({super.key});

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
            title: const Text('Repair'),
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
                      colors: [FD.green, FD.success],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Doorstep Repair', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 6),
                      Text('Expert technicians · Genuine parts · 6-month warranty', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85))),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _Badge('🔧', '30-Min Fix'),
                          const SizedBox(width: 8),
                          _Badge('✅', '6-Mo Warranty'),
                          const SizedBox(width: 8),
                          _Badge('🏠', 'At Home'),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Common Issues
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Common Issues', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading)),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.95,
                        children: K.repairIssues.take(6).map((issue) => _IssueCard(
                          icon: issue['icon'] as String,
                          label: issue['label'] as String,
                          price: (issue['cost'] as int),
                        )).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Brand selection
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select Brand', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading)),
                      const SizedBox(height: 4),
                      const Text('Choose your phone brand to see models', style: TextStyle(fontSize: 13, color: FD.secondaryText)),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.1,
                        children: _repairBrands.map((brand) => _BrandCard(
                          name: brand,
                          onTap: () => context.push('/repair/${Uri.encodeComponent(brand)}'),
                        )).toList(),
                      ),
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

class _Badge extends StatelessWidget {
  final String icon;
  final String label;
  const _Badge(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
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

class _IssueCard extends StatelessWidget {
  final String icon;
  final String label;
  final int price;
  const _IssueCard({required this.icon, required this.label, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: FD.heading), textAlign: TextAlign.center, maxLines: 2),
          const SizedBox(height: 3),
          Text('From ₹$price', style: const TextStyle(fontSize: 10, color: FD.success, fontWeight: FontWeight.w600)),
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
