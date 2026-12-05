import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('About Fundu'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [FD.bgCard, FD.violet]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: const Center(child: Text('F', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: FD.primary))),
                  ),
                  const SizedBox(height: 16),
                  const Text('Fundu', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text("India's Trusted Phone Marketplace", style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Mission
            _Section(
              title: 'Our Mission',
              content: 'Fundu is building India\'s most trusted phone resale ecosystem. We connect millions of phone users to sell old devices, buy certified refurbished phones, and get doorstep repairs — all at fair prices with full transparency.',
            ),
            const SizedBox(height: 16),

            // Stats
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FD.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: const [
                  _StatItem('19K+', 'Pincodes'),
                  _StatItem('12,400+', 'Customers'),
                  _StatItem('4.9★', 'Rating'),
                  _StatItem('100+', 'Cities'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _Section(title: 'What We Do', content: '• Sell Your Phone — Get instant price, free pickup\n• Buy Refurbished — Certified quality with warranty\n• Doorstep Repair — Expert technicians at home\n• Recycle — Earn cash, save the planet'),
            const SizedBox(height: 16),

            _Section(title: 'Why Fundu?', content: 'Unlike classifieds, every transaction is secure. Unlike local shops, we offer best prices. Our certified refurb process includes 30-point QC checks, genuine parts, and backed warranties.'),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: () async {
                final uri = Uri.parse('https://wa.me/${K.wa}');
                if (await canLaunchUrl(uri)) launchUrl(uri);
              },
              icon: const Icon(Icons.chat),
              label: const Text('Chat with Us'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            ),
            const SizedBox(height: 24),

            // Legal links
            const Text('Legal', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 10),
            _LegalLink(label: 'Terms and Conditions', route: '/terms'),
            _LegalLink(label: 'Privacy Policy', route: '/privacy'),
            _LegalLink(label: 'Cancellation & Refund Policy', route: '/refund-policy'),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String content;
  const _Section({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
        const SizedBox(height: 8),
        Text(content, style: const TextStyle(fontSize: 13, color: FD.secondaryText, height: 1.6)),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: FD.primary)),
        Text(label, style: const TextStyle(fontSize: 10, color: FD.secondaryText)),
      ],
    );
  }
}

class _LegalLink extends StatelessWidget {
  final String label;
  final String route;
  const _LegalLink({required this.label, required this.route});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(route),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: FD.border),
        ),
        child: Row(children: [
          const Icon(Icons.description_outlined, size: 18, color: FD.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: FD.heading))),
          const Icon(Icons.arrow_forward_ios, size: 13, color: FD.secondaryText),
        ]),
      ),
    );
  }
}
