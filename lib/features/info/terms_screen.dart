import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Terms and Conditions'),
        backgroundColor: FD.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header('Terms and Conditions'),
            _sub('Last updated: 2026'),
            const SizedBox(height: 16),

            _section('Who we are',
                'thefundu.com and the Fundu apps are run by Esterline Bonaparte Corporation Private Limited (CIN U95111UP2026PTC252407), registered office ED 476, Sector Q, Aliganj, Lucknow 226024, Uttar Pradesh, under the name Fundu. By using our services you agree to these terms.'),

            _section('Our services',
                '• Sale of pre-owned phones, laptops and spare parts\n• Buying your old device\n• Doorstep device repair'),

            _section('Your account',
                'You must be at least 18 years old, give correct details and keep your password and OTPs private. We may suspend an account used for fraud or misuse.'),

            _section('Buying from us',
                'Products are pre-owned unless the listing says otherwise. The listing shows the condition, storage, price and warranty. An order is accepted when we confirm it. We may cancel an order if the item is unavailable, the price is shown wrongly or fraud is suspected. Anything you paid is refunded in full. You can pay by Cash on Delivery or, where offered, online through Razorpay. We do not store your card details.'),

            _section('Selling your device to us',
                'You confirm that you own the device, or have the right to sell it, and that it is not stolen, blacklisted or under finance. We may ask for the IMEI number, photos and a government ID. The online price is an estimate based on your answers. The final price is set after inspection. You may refuse it, and then we do not buy the device. Before handover, back up your data and sign out of iCloud, Google and other accounts. We cannot buy a device with an activation lock. Once you accept payment and hand over the device, the sale is final.'),

            _section('Repairs',
                'The price shown is based on the fault you describe. If inspection finds a different fault, we tell you the new price before doing the work. Back up your data first. Repairs can cause data loss. Water-damaged or previously opened devices can have further faults that appear during repair.'),

            _section('Cancellations, refunds and delivery',
                'Our Cancellation and Refund Policy and our Shipping and Delivery Policy are part of these terms.'),

            _section('Liability',
                'To the extent the law allows, our liability for an order or service is limited to the amount you paid for it. Nothing here removes your rights as a consumer.'),

            _section('Law and disputes',
                'Indian law applies. The courts at Lucknow have jurisdiction, subject to your rights under consumer law.'),

            _section('Changes',
                'We may update these terms. The date on this page shows the latest version.'),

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
