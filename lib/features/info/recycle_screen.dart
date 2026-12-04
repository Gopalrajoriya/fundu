import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class RecycleScreen extends StatelessWidget {
  const RecycleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Recycle'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [FD.green, FD.success]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.recycling, size: 44, color: Colors.white),
                  const SizedBox(height: 14),
                  const Text('Recycle Responsibly', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text('Turn your old gadgets into cash. Help the planet.', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.9))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text('What We Accept', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: ['Old Smartphones', 'Feature Phones', 'Tablets', 'Laptops', 'Accessories', 'Chargers', 'Earphones', 'Power Banks']
                  .map((item) => Chip(
                    label: Text(item),
                    backgroundColor: FD.lightGrey,
                    labelStyle: const TextStyle(fontSize: 12, color: FD.success, fontWeight: FontWeight.w600),
                    side: const BorderSide(color: FD.success),
                  ))
                  .toList(),
            ),

            const SizedBox(height: 20),
            const Text('How It Works', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 10),
            _Step('1', 'Submit Your Device', 'Tell us what devices you want to recycle'),
            _Step('2', 'Get a Price Estimate', 'We evaluate and give you the best price'),
            _Step('3', 'Free Pickup', 'Our agent picks up from your door'),
            _Step('4', 'Get Paid', 'Instant payment to your account'),

            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.go('/sell'),
              icon: const Icon(Icons.recycling),
              label: const Text('Start Recycling'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: FD.success,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: FD.lightGrey,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FD.success.withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.eco, color: FD.success, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Every recycled device prevents 70kg of CO₂ emissions. Join 12,400+ customers making a difference!',
                      style: TextStyle(fontSize: 12, color: FD.green),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String num;
  final String title;
  final String desc;
  const _Step(this.num, this.title, this.desc);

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
            width: 34, height: 34,
            decoration: BoxDecoration(color: FD.success, borderRadius: BorderRadius.circular(17)),
            child: Center(child: Text(num, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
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
