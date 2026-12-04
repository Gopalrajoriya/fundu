import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';

class RepairScheduleScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> repairData;
  const RepairScheduleScreen({super.key, required this.repairData});

  @override
  ConsumerState<RepairScheduleScreen> createState() => _RepairScheduleScreenState();
}

class _RepairScheduleScreenState extends ConsumerState<RepairScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _problemDetailCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  int _selectedSlotIdx = 0;

  bool _pincodeVerifying = false;
  bool _pincodeVerified = false;
  String? _pincodeArea;
  String? _pincodeError;
  String? _verifiedCity;
  String? _verifiedState;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).state.user;
    if (user != null) {
      _nameCtrl.text = user.name ?? '';
      _phoneCtrl.text = user.phone ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _pincodeCtrl.dispose();
    _localityCtrl.dispose();
    _addressCtrl.dispose();
    _problemDetailCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyPincode() async {
    final pin = _pincodeCtrl.text.trim();
    if (pin.length != 6) {
      setState(() => _pincodeError = 'Enter a valid 6-digit pincode');
      return;
    }
    setState(() {
      _pincodeVerifying = true;
      _pincodeError = null;
      _pincodeVerified = false;
    });
    try {
      final postal = await API.instance.verifyPincode(pin);
      if (postal != null && postal['valid'] == true) {
        setState(() {
          _pincodeVerified = true;
          _pincodeArea = postal['displayLabel'] as String?;
          _verifiedCity = postal['city'] as String?;
          _verifiedState = postal['state'] as String?;
          _pincodeVerifying = false;
        });
      } else {
        setState(() {
          _pincodeError = 'Repair not available at this pincode';
          _pincodeVerifying = false;
        });
      }
    } catch (_) {
      setState(() {
        _pincodeError = 'Could not verify. Try again.';
        _pincodeVerifying = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 14)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_pincodeVerified) {
      setState(() => _pincodeError = 'Please verify your pincode first');
      return;
    }

    setState(() => _submitting = true);

    try {
      final user = ref.read(authProvider).state.user;
      final otp = (1000 + Random().nextInt(9000)).toString();
      final pickupDate = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final pickupAddress = '${_addressCtrl.text.trim()}, ${_localityCtrl.text.trim()}, ${_verifiedCity ?? ''}, ${_verifiedState ?? ''}';

      final data = {
        'user_id': user?.id,
        'customer_name': _nameCtrl.text.trim(),
        'customer_phone': _phoneCtrl.text.trim(),
        'customer_email': user?.email,
        'brand': widget.repairData['brand'],
        'model': widget.repairData['model'],
        'problem': widget.repairData['problem'],
        'problem_detail': _problemDetailCtrl.text.trim(),
        'estimated_cost': widget.repairData['estimated_cost'],
        'pickup_address': pickupAddress,
        'pickup_area': '${_verifiedCity ?? _localityCtrl.text.trim()}, ${_verifiedState ?? ''}',
        'pickup_date': pickupDate,
        'pickup_slot': K.slots[_selectedSlotIdx],
        'status': 'pending',
        'delivery_otp': otp,
      };

      final result = await API.instance.insert('repair_bookings', data);
      if (!mounted) return;

      context.pushReplacement('/repair-success', extra: {
        'booking_id': result?['id']?.toString() ?? 'RB${DateTime.now().millisecondsSinceEpoch}',
        'delivery_otp': otp,
        'brand': widget.repairData['brand'],
        'model': widget.repairData['model'],
        'problem': widget.repairData['problem'],
        'estimated_cost': widget.repairData['estimated_cost'],
        'pickup_date': pickupDate,
        'pickup_slot': K.slots[_selectedSlotIdx],
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Book Repair'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FD.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Repair Summary', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
                    const Divider(height: 16),
                    _summaryRow('Device', '${widget.repairData['brand']} ${widget.repairData['model']}'),
                    _summaryRow('Issues', widget.repairData['problem'] as String? ?? '-'),
                    _summaryRow('Estimated Cost', K.inr((widget.repairData['estimated_cost'] as num?)?.toInt() ?? 0)),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Contact info
              const Text('Contact Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
              const SizedBox(height: 12),

              const FormLabel(text: 'Full Name', required: true),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(hintText: 'Your full name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Mobile Number', required: true),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: '10-digit mobile number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  prefixText: '+91 ',
                  counterText: '',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Phone is required';
                  if (v.trim().length != 10) return 'Enter valid 10-digit number';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Pickup address
              const Text('Pickup Address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
              const SizedBox(height: 12),

              const FormLabel(text: 'Pincode', required: true),
              PincodeField(
                controller: _pincodeCtrl,
                isVerifying: _pincodeVerifying,
                isVerified: _pincodeVerified,
                verifiedArea: _pincodeArea,
                errorText: _pincodeError,
                onVerify: _verifyPincode,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Locality', required: true),
              TextFormField(
                controller: _localityCtrl,
                decoration: const InputDecoration(hintText: 'Your locality/area', prefixIcon: Icon(Icons.place_outlined)),
                validator: (v) => v == null || v.trim().isEmpty ? 'Locality is required' : null,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Full Address', required: true),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'House no., street, landmark...'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Address is required' : null,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Problem Details (optional)'),
              TextFormField(
                controller: _problemDetailCtrl,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Describe the issue in detail...'),
              ),
              const SizedBox(height: 20),

              // Schedule
              const Text('Pickup Schedule', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
              const SizedBox(height: 12),

              const FormLabel(text: 'Date', required: true),
              GestureDetector(
                onTap: _selectDate,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: FD.lightGrey,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: FD.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 18, color: FD.secondaryText),
                      const SizedBox(width: 10),
                      Text(DateFormat('EEE, MMM d, yyyy').format(_selectedDate),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      const Spacer(),
                      const Icon(Icons.arrow_drop_down, color: FD.secondaryText),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Time Slot', required: true),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(K.slots.length, (i) {
                  final isSelected = _selectedSlotIdx == i;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSlotIdx = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? FD.violet : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: isSelected ? FD.violet : FD.border, width: isSelected ? 2 : 1),
                      ),
                      child: Text(K.slots[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : FD.textPrimary)),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 28),

              LoadingButton(
                isLoading: _submitting,
                label: 'Confirm Booking',
                onPressed: _submit,
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12, color: FD.secondaryText))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: FD.heading))),
        ],
      ),
    );
  }
}
