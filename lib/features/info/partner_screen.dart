import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';

class PartnerScreen extends StatelessWidget {
  const PartnerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Partner Program'),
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
                gradient: const LinearGradient(colors: [FD.orange, FD.orange]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.handshake, size: 40, color: Colors.white),
                  const SizedBox(height: 14),
                  const Text('Become a Fundu Partner', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text('Earn extra income by becoming our repair partner or franchise owner.', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.9))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text('Partnership Options', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 12),

            _PartnerOption(
              icon: Icons.build,
              title: 'Repair Partner',
              desc: 'Earn by doing repairs. Get certified, receive leads.',
              badge: 'High Demand',
              badgeColor: FD.success,
            ),
            _PartnerOption(
              icon: Icons.store,
              title: 'Franchise Partner',
              desc: 'Open a Fundu store in your city.',
              badge: 'Limited Slots',
              badgeColor: FD.orange,
            ),
            _PartnerOption(
              icon: Icons.people,
              title: 'Referral Partner',
              desc: 'Earn commissions by referring customers.',
              badge: 'Easy Start',
              badgeColor: FD.violet,
            ),

            const SizedBox(height: 20),

            const Text('Benefits', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 10),
            ...[
              '💰 Earn ₹20,000+ per month',
              '📱 Access to Fundu partner app',
              '🎓 Free training & certification',
              '🏆 Performance bonuses',
              '📞 Dedicated partner support',
            ].map((b) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(b.substring(0, 2), style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Text(b.substring(3), style: const TextStyle(fontSize: 13, color: FD.secondaryText)),
                ],
              ),
            )),

            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.parse('https://wa.me/${K.wa}?text=I want to become a Fundu Partner');
                if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.chat),
              label: const Text('Apply Now'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: FD.orange),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/contact'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              child: const Text('Learn More'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartnerOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final String badge;
  final Color badgeColor;

  const _PartnerOption({required this.icon, required this.title, required this.desc, required this.badge, required this.badgeColor});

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
            width: 44, height: 44,
            decoration: BoxDecoration(color: badgeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: badgeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: badgeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                      child: Text(badge, style: TextStyle(fontSize: 10, color: badgeColor, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                Text(desc, style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
