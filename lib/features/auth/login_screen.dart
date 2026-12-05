import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? redirectTo;
  const LoginScreen({super.key, this.redirectTo});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    // Default to Email tab (tab index 1) since OTP SMS is currently unavailable
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: 1);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _onLoginSuccess() {
    final redirect = widget.redirectTo;
    if (redirect != null && redirect.isNotEmpty) {
      context.go(redirect);
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FD.lightGrey,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Logo
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: FD.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('F', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Welcome to Fundu', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: FD.heading)),
              const SizedBox(height: 4),
              const Text('Login to continue', style: TextStyle(fontSize: 14, color: FD.secondaryText)),
              const SizedBox(height: 24),

              // Tabs
              Container(
                decoration: BoxDecoration(
                  color: FD.lightGrey,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  indicator: BoxDecoration(
                    color: FD.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: FD.textSecondary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  tabs: const [Tab(text: 'Mobile OTP'), Tab(text: 'Email')],
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                height: 420,
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _OtpLoginForm(onSuccess: _onLoginSuccess, tabCtrl: _tabCtrl),
                    _EmailLoginForm(onSuccess: _onLoginSuccess),
                  ],
                ),
              ),

              const Divider(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? ", style: TextStyle(fontSize: 13, color: FD.secondaryText)),
                  GestureDetector(
                    onTap: () => context.push('/register'),
                    child: const Text('Register', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: FD.primary)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── OTP Login Form ───────────────────────────────────────────────────────────

class _OtpLoginForm extends ConsumerStatefulWidget {
  final VoidCallback onSuccess;
  final TabController tabCtrl;
  const _OtpLoginForm({required this.onSuccess, required this.tabCtrl});

  @override
  ConsumerState<_OtpLoginForm> createState() => _OtpLoginFormState();
}

class _OtpLoginFormState extends ConsumerState<_OtpLoginForm> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length != 10) {
      setState(() => _error = 'Enter a valid 10-digit mobile number');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final result = await ref.read(authProvider.notifier).sendOtp(phone);

    if (result.success) {
      setState(() {
        _loading = false;
        _otpSent = true;
        _error = null;
      });
    } else {
      final msg = result.serverMessage ?? '';
      // SMS provider down — switch to Email tab automatically
      final smsDown = msg.toLowerCase().contains('could not send') ||
          msg.toLowerCase().contains('try again in a few') ||
          msg.toLowerCase().contains('too many requests');
      if (smsDown) {
        setState(() { _loading = false; _otpSent = false; });
        // Auto-switch to Email tab with explanation
        widget.tabCtrl.animateTo(1);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SMS service temporarily unavailable. Please login with Email.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      } else {
        setState(() {
          _loading = false;
          _otpSent = false;
          _error = msg.isNotEmpty ? msg : 'Could not send OTP. Please try Email login.';
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.trim().length < 4) {
      setState(() => _error = 'Enter the OTP sent to your phone');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final ok = await ref.read(authProvider.notifier).verifyOtp(
      _phoneCtrl.text.trim(),
      _otpCtrl.text.trim(),
    );
    if (ok) {
      widget.onSuccess();
    } else {
      final authErr = ref.read(authProvider).error ?? '';
      setState(() {
        // Show exact backend error — no generic "Network error"
        if (authErr.contains('Incorrect OTP')) {
          _error = 'Incorrect OTP. Please check and try again.';
        } else if (authErr.contains('expired') || authErr.contains('Expired')) {
          _error = 'OTP has expired. Please request a new one.';
        } else if (authErr.contains('attempts')) {
          _error = authErr; // Show "X attempt(s) remaining"
        } else if (authErr.contains('not found') || authErr.contains('Account')) {
          _error = 'Phone number not registered. Please sign up first.';
        } else {
          _error = authErr.isNotEmpty ? authErr : 'OTP verification failed. Try again.';
        }
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_error != null)
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: FD.background, borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 16, color: FD.error),
                const SizedBox(width: 6),
                Expanded(child: Text(_error!, style: const TextStyle(fontSize: 12, color: FD.error))),
              ],
            ),
          ),

        const FormLabel(text: 'Mobile Number', required: true),
        TextFormField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          enabled: !_otpSent,
          decoration: const InputDecoration(
            hintText: '10-digit mobile number',
            prefixIcon: Icon(Icons.phone_outlined),
            prefixText: '+91 ',
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),

        if (!_otpSent)
          LoadingButton(
            isLoading: _loading,
            label: 'Send OTP',
            onPressed: _sendOtp,
          ),

        if (_otpSent) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: FD.lightGrey, borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 16, color: FD.success),
                const SizedBox(width: 6),
                Text('OTP sent to +91${_phoneCtrl.text.trim()}', style: const TextStyle(fontSize: 12, color: FD.success)),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => _otpSent = false),
                  child: const Text('Change', style: TextStyle(fontSize: 12, color: FD.primary, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const FormLabel(text: 'Enter OTP', required: true),
          Pinput(
            controller: _otpCtrl,
            length: 6,
            defaultPinTheme: PinTheme(
              width: 48, height: 48,
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading),
              decoration: BoxDecoration(
                color: FD.lightGrey,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FD.border),
              ),
            ),
            focusedPinTheme: PinTheme(
              width: 48, height: 48,
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.primary),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FD.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          LoadingButton(
            isLoading: _loading,
            label: 'Verify & Login',
            onPressed: _verifyOtp,
          ),
        ],
      ],
    );
  }
}

// ─── Email Login Form ─────────────────────────────────────────────────────────

class _EmailLoginForm extends ConsumerStatefulWidget {
  final VoidCallback onSuccess;
  const _EmailLoginForm({required this.onSuccess});

  @override
  ConsumerState<_EmailLoginForm> createState() => _EmailLoginFormState();
}

class _EmailLoginFormState extends ConsumerState<_EmailLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _showPass = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    final ok = await ref.read(authProvider.notifier).loginWithEmail(
      _emailCtrl.text.trim(),
      _passCtrl.text,
    );
    if (ok) {
      widget.onSuccess();
    } else {
      setState(() {
        _error = ref.read(authProvider).error ?? 'Invalid email or password';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: FD.background, borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: FD.error),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_error!, style: const TextStyle(fontSize: 12, color: FD.error))),
                ],
              ),
            ),

          const FormLabel(text: 'Email', required: true),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(hintText: 'your@email.com', prefixIcon: Icon(Icons.email_outlined)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@')) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 12),

          const FormLabel(text: 'Password', required: true),
          TextFormField(
            controller: _passCtrl,
            obscureText: !_showPass,
            decoration: InputDecoration(
              hintText: 'Your password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _showPass = !_showPass),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password is required';
              return null;
            },
          ),
          const SizedBox(height: 20),

          LoadingButton(
            isLoading: _loading,
            label: 'Login',
            onPressed: _login,
          ),
        ],
      ),
    );
  }
}
