import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class BuyLaptopsScreen extends StatelessWidget {
  const BuyLaptopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buy Laptops'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [FD.bgCard, FD.violet]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.laptop, size: 40, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text('Certified Refurbished Laptops', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text('Coming Soon! We\'re curating the best refurbished laptops for you.',
                    style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text('Why Fundu Laptops?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 12),
            _FeatureCard(icon: Icons.verified, title: 'Grade A Certified', desc: 'Every laptop tested for performance, battery, and cosmetic condition'),
            _FeatureCard(icon: Icons.build, title: '6-Month Warranty', desc: 'Hardware warranty on all components'),
            _FeatureCard(icon: Icons.local_shipping, title: 'Free Delivery', desc: 'Doorstep delivery pan India'),
            _FeatureCard(icon: Icons.currency_rupee, title: 'Best Prices', desc: '30–60% off original price'),

            const SizedBox(height: 24),
            const Text('Get Notified', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 8),
            Text('Be the first to know when we launch laptops.', style: TextStyle(fontSize: 13, color: FD.secondaryText)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You\'ll be notified when laptops launch!')),
                );
              },
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Notify Me'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push('/contact'),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Contact Us'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  const _FeatureCard({required this.icon, required this.title, required this.desc});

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
            width: 40, height: 40,
            decoration: BoxDecoration(color: FD.lightGrey, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: FD.primary, size: 20),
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
