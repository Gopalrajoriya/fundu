import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class RefundScreen extends StatelessWidget {
  const RefundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Cancellation & Refund'),
        backgroundColor: FD.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header('Cancellation, Return and Refund Policy'),
            _sub('How to cancel a Fundu order, the 7-day replacement for defects, warranty and how refunds are paid.'),
            const SizedBox(height: 16),

            _section('Cancelling an order',
                'You can cancel from your dashboard any time before delivery.\n\n'
                '• Paid online and cancelled before dispatch: we start the refund when you cancel. Our team may verify some payments first.\n'
                '• Paid online and cancelled after dispatch: we refund after the device is back with us and passes our check.\n'
                '• Cash on Delivery with nothing paid: there is nothing to refund.'),

            _section('7-day replacement for defects',
                'If your phone or laptop has a technical defect that was not described in the listing, tell us within 7 days of delivery. After checking it, we replace it with an identical certified device, or refund you in full if we cannot.\n\nReturns for other reasons, such as a change of mind, are not accepted after delivery. Please use the open-box check at delivery.'),

            _section('Conditions for a return',
                '• It is the same device (the IMEI or serial number must match), with the accessories and bill supplied\n'
                '• There is no damage after delivery: breakage, liquid damage, or opening or repair by others\n'
                '• Account locks and passcodes are removed'),

            _section('How to ask',
                'Write to support@thefundu.com or call +91 6390 616 616 with your order number. Return pickup is free.'),

            _section('How refunds are paid',
                'Online payments go back the way you paid. Banks usually take 5 to 7 working days to show the money. Cash on Delivery orders are refunded by UPI or bank transfer within 48 hours of approval.'),

            _section('Warranty',
                'A pre-owned device carries the warranty shown on its product page. It covers hardware faults in normal use. It does not cover physical or liquid damage, work by others, software changes or normal wear.'),

            _section('Repairs',
                'You can cancel a repair booking free of charge before work starts. There is no visit fee. A repaired part carries the warranty shown for that service, and a fault in it is fixed free. This does not cover new physical or liquid damage.'),

            _section('Spare parts', 'Spare parts cannot be returned.'),

            _section('Selling to us',
                'After you accept payment and hand over your device, the sale cannot be cancelled.'),

            _section('Your rights',
                'Nothing in this policy removes your rights as a consumer.'),

            _section('Contact and grievances',
                'Grievance Officer: Fundu Support Team\nEmail: support@thefundu.com\nPhone: +91 6390 616 616\n\nWe acknowledge a complaint within 48 hours and aim to resolve it within one month.'),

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
