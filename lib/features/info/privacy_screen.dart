import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: FD.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header('Privacy Policy'),
            _sub('What personal data Fundu collects, why, who it is shared with and your choices.'),
            const SizedBox(height: 16),

            _section('What we collect',
                '• Account and contact: name, mobile number, email, address, area and pincode\n'
                '• Orders and bookings: items, prices, payment method and status, delivery or pickup slot, and messages to our support\n'
                '• Selling a device: model, condition answers, IMEI number and photo, device photos, payout details (UPI or bank), and a government ID where required\n'
                '• Partners and vendors: identity, business and payout documents\n'
                '• Location: only if you allow it in your browser or app, for example to track a visit\n'
                '• Technical: error reports from your browser (kept for 30 days) and visit statistics'),

            _section('Why we use it',
                'To create your account, send OTPs, deliver orders, pick up and repair devices, pay you, give refunds and warranty service, prevent fraud and the sale of stolen devices, send service messages and meet legal duties.'),

            _section('Who we share it with',
                'We do not sell your personal data. We share only what is needed with:\n\n'
                '• Our delivery, pickup and repair staff and partner vendors\n'
                '• Service providers: Vercel, Render, MongoDB Atlas, Cloudinary, Google Firebase, Hostinger, EmailJS, Razorpay, Cloudflare and our WhatsApp and SMS messaging providers\n'
                '• Police, courts or authorities when the law requires it'),

            _section('Where data is processed',
                'Some of these providers may process data outside India.'),

            _section('Storage on your device',
                'We use your device\'s local storage to keep you signed in and to remember your cart and choices.'),

            _section('How long we keep it',
                'As long as your account is active, and afterwards as long as tax, legal or fraud-prevention duties need it.'),

            _section('Data on devices you sell or give for repair',
                'Back up and erase your data before you hand over a device you are selling. During a repair our staff access only what is needed to test the device.'),

            _section('Security',
                'We use encrypted connections, hashed passwords and restricted staff access. No system is completely secure.'),

            _section('Your choices',
                'You can ask to see, correct or delete your data, or withdraw consent, by writing to support@thefundu.com. Some records must be kept by law.'),

            _section('Children',
                'Our services are for people aged 18 and above.'),

            _section('Contact and grievances',
                'Grievance Officer: Fundu Support Team\nEmail: support@thefundu.com\nPhone: +91 6390 616 616\n\nWe acknowledge a complaint within 48 hours and aim to resolve it within one month.\n\nEsterline Bonaparte Corporation Private Limited\nCIN U95111UP2026PTC252407\nED 476, Sector Q, Aliganj, Lucknow 226024, Uttar Pradesh.'),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _header(String text) => Text(text,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: FD.heading));

  Widget _sub(String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text, style: const TextStyle(fontSize: 12, color: FD.secondaryText)));

  Widget _section(String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: FD.heading)),
        const SizedBox(height: 6),
        Text(body, style: const TextStyle(fontSize: 13, color: FD.secondaryText, height: 1.6)),
        const Divider(height: 24),
      ]));
}
