import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nameCtrl.text = user?.name ?? '';
    _emailCtrl.text = user?.email ?? '';
    _phoneCtrl.text = user?.phone ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await API.instance.update(
        'profiles',
        filters: [{'field': 'id', 'op': 'eq', 'value': user.id}],
        values: {
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
        },
      );
      setState(() { _editing = false; _saving = false; });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated!')),
      );
    } catch (e) {
      setState(() => _saving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update profile')),
      );
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              Navigator.pop(ctx);
              context.go('/');
            },
            child: const Text('Logout', style: TextStyle(color: FD.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile'), backgroundColor: FD.violet, foregroundColor: Colors.white),
        body: EmptyState(
          message: 'Please login to view your profile',
          icon: Icons.person_outline,
          actionLabel: 'Login',
          onAction: () => context.push('/login'),
        ),
      );
    }

    final initials = (user.name?.isNotEmpty == true
        ? user.name![0].toUpperCase()
        : user.email?.isNotEmpty == true
            ? user.email![0].toUpperCase()
            : 'U');

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _editing = true),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar
            CircleAvatar(
              radius: 44,
              backgroundColor: FD.violet,
              child: Text(initials, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
            const SizedBox(height: 12),
            Text(user.name ?? 'User', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: FD.heading)),
            if (user.email != null)
              Text(user.email!, style: const TextStyle(fontSize: 13, color: FD.secondaryText)),

            const SizedBox(height: 24),

            // Profile form
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel(text: 'Full Name'),
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: _editing,
                    decoration: const InputDecoration(hintText: 'Your name', prefixIcon: Icon(Icons.person_outline)),
                  ),
                  const SizedBox(height: 12),

                  const FormLabel(text: 'Email'),
                  TextFormField(
                    controller: _emailCtrl,
                    enabled: _editing,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: 12),

                  const FormLabel(text: 'Mobile'),
                  TextFormField(
                    controller: _phoneCtrl,
                    enabled: _editing,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(hintText: 'Phone', prefixIcon: Icon(Icons.phone_outlined)),
                  ),

                  if (_editing) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _editing = false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LoadingButton(
                            isLoading: _saving,
                            label: 'Save',
                            onPressed: _save,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Quick links
            _ProfileLink(icon: Icons.dashboard_outlined, label: 'My Dashboard', onTap: () => context.push('/dashboard')),
            _ProfileLink(icon: Icons.sell_outlined, label: 'My Sell Requests', onTap: () => context.push('/dashboard')),
            _ProfileLink(icon: Icons.build_outlined, label: 'My Repairs', onTap: () => context.push('/dashboard')),
            _ProfileLink(icon: Icons.shopping_bag_outlined, label: 'My Orders', onTap: () => context.push('/dashboard')),
            _ProfileLink(icon: Icons.help_outline, label: 'Help & Support', onTap: () => context.push('/contact')),
            _ProfileLink(icon: Icons.info_outline, label: 'About Fundu', onTap: () => context.push('/about')),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: FD.error),
                label: const Text('Logout', style: TextStyle(color: FD.error)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: FD.error),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ProfileLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileLink({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: FD.primary, size: 20),
      title: Text(label, style: const TextStyle(fontSize: 14, color: FD.heading, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: FD.secondaryText),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}
