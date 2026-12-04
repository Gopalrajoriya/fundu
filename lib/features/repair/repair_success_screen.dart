import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';

class RepairSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const RepairSuccessScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final bookingId = data['booking_id'] as String? ?? 'RB000000';
    final otp = data['delivery_otp'] as String? ?? '0000';
    final brand = data['brand'] as String? ?? '';
    final model = data['model'] as String? ?? '';
    final problem = data['problem'] as String? ?? '';
    final cost = (data['estimated_cost'] as num?)?.toInt() ?? 0;
    final pickupDate = data['pickup_date'] as String? ?? '';
    final pickupSlot = data['pickup_slot'] as String? ?? '';

    return Scaffold(
      backgroundColor: FD.lightGrey,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: FD.lightGrey,
                  shape: BoxShape.circle,
                  border: Border.all(color: FD.success.withOpacity(0.3), width: 3),
                ),
                child: const Icon(Icons.build_circle, color: FD.success, size: 44),
              ),
              const SizedBox(height: 16),
              const Text('Repair Booked!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: FD.heading)),
              const SizedBox(height: 8),
              const Text('Our technician will arrive at your doorstep', style: TextStyle(fontSize: 14, color: FD.secondaryText), textAlign: TextAlign.center),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FD.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Booking Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: FD.heading)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: FD.lightGrey, borderRadius: BorderRadius.circular(6)),
                          child: const Text('Confirmed', style: TextStyle(fontSize: 11, color: FD.success, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    repairRow('Booking ID', '#$bookingId'),
                    repairRow('Device', '$brand $model'),
                    repairRow('Issues', problem),
                    repairRow('Estimated Cost', K.inr(cost)),
                    if (pickupDate.isNotEmpty) repairRow('Date', pickupDate),
                    if (pickupSlot.isNotEmpty) repairRow('Slot', pickupSlot),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [FD.green, FD.success]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text('Delivery OTP', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(otp, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 8)),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.copy, color: Colors.white60, size: 18),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: otp));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OTP copied!')));
                          },
                        ),
                      ],
                    ),
                    const Text('Share with technician at the time of repair', style: TextStyle(color: Colors.white60, fontSize: 11), textAlign: TextAlign.center),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: () => context.push('/dashboard'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: const Text('View Dashboard'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.go('/repair'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: const Text('Book Another Repair'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.go('/'),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget repairRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 100, child: Text(label, style: const TextStyle(fontSize: 12, color: FD.secondaryText))),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: FD.heading), textAlign: TextAlign.right)),
      ],
    ),
  );
}
