import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Contact Us'),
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
                gradient: const LinearGradient(colors: [FD.violet, FD.bgCard]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.support_agent, size: 36, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text('We\'re here to help!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('Reach us via WhatsApp, call, or email.', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _ContactCard(
              icon: Icons.chat,
              label: 'WhatsApp',
              value: '+91 98391 22345',
              color: const Color(0xFF25D366),
              onTap: () => _launch('https://wa.me/${K.wa}?text=Hi Fundu, I need help'),
            ),
            const SizedBox(height: 10),
            _ContactCard(
              icon: Icons.phone,
              label: 'Call Us',
              value: '+91-9839122345',
              color: FD.primary,
              onTap: () => _launch('tel:${K.phone}'),
            ),
            const SizedBox(height: 10),
            _ContactCard(
              icon: Icons.email,
              label: 'Email',
              value: 'support@thefundu.com',
              color: FD.orange,
              onTap: () => _launch('mailto:support@thefundu.com'),
            ),

            const SizedBox(height: 20),
            const Text('Business Hours', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FD.border),
              ),
              child: Column(
                children: const [
                  _HoursRow('Monday - Saturday', '9:00 AM - 8:00 PM'),
                  _HoursRow('Sunday', '10:00 AM - 6:00 PM'),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text('Quick Help', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
            const SizedBox(height: 8),
            ...[
              'How to sell my phone?',
              'Track my order',
              'Repair warranty policy',
              'Payment options',
              'Cancellation policy',
            ].map((q) => ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
              leading: const Icon(Icons.help_outline, size: 18, color: FD.primary),
              title: Text(q, style: const TextStyle(fontSize: 13, color: FD.heading)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: FD.secondaryText),
              onTap: () => _launch('https://wa.me/${K.wa}?text=Hello, I have a question about: $q'),
            )),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _ContactCard({
    required this.icon, required this.label, required this.value,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FD.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
                  Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FD.heading)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 14, color: color),
          ],
        ),
      ),
    );
  }
}

class _HoursRow extends StatelessWidget {
  final String day;
  final String hours;
  const _HoursRow(this.day, this.hours);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(day, style: const TextStyle(fontSize: 13, color: FD.secondaryText))),
          Text(hours, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FD.heading)),
        ],
      ),
    );
  }
}
