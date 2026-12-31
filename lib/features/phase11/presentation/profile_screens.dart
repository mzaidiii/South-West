import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../addresses/presentation/providers/addresses_controller.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/phase11_repository.dart';
import 'providers/phase11_providers.dart';

/// Profile & Settings screen strictly matching Figma `5:14275`:
/// - Signed-in header with initials avatar + edit button
/// - Guest state CTA (`You're browsing as a guest` → `Create account`)
/// - Account links (`Addresses`, `Favorites`, `Shopping lists`, `Viewed history`,
///   `Stock alerts`, `Notifications`), `Appearance`, `Help center`,
///   `Terms & privacy`, and `Log out` confirmation dialog.
/// - Omits `Payment methods` (**G4**) and `Marketplace` (**G6**).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          "You'll need to sign in again to access saved addresses, order history, and lists.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.textDangerAccessible,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) context.go('/welcome');
  }

  String _initials(String? name) {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final isAuth = auth.isAuthenticated;
    final user = auth.customer;
    final addressCount =
        ref.watch(addressesControllerProvider).asData?.value.length ?? 0;

    return Phase8Scaffold(
      title: 'Profile',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (isAuth) ...[
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: AppColors.actionPrimary,
                      child: Text(
                        _initials(user?.name),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      user?.name ?? 'Customer',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    if (user?.email != null && user!.email!.isNotEmpty)
                      Text(
                        user.email!,
                        style: AppTypography.bodySecondary,
                      ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => context.push('/profile/edit'),
                      child: const Text(
                        'Edit profile',
                        style: TextStyle(
                          color: AppColors.actionPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Center(
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: Color(0xFFE5E5EA),
                      child: Icon(
                        Icons.person_outline,
                        size: 32,
                        color: AppColors.labelSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "You're browsing as a guest",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Create an account to save addresses, lists, and order history.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => context.go('/welcome'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          'Create account',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),
            const _SectionHeader('Your account'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.location_on_outlined,
                  label: 'Addresses',
                  trailingText: isAuth
                      ? (addressCount > 0 ? '$addressCount saved' : 'None')
                      : 'Not saved',
                  onTap: () => context.push('/addresses'),
                ),
                _MenuRow(
                  icon: Icons.favorite_border,
                  label: 'Favorites',
                  onTap: () => context.push('/favorites'),
                ),
                _MenuRow(
                  icon: Icons.checklist_outlined,
                  label: 'Shopping lists',
                  onTap: () => context.push('/lists'),
                ),
                _MenuRow(
                  icon: Icons.history,
                  label: 'Recently viewed',
                  onTap: () => context.push('/recently-viewed'),
                ),
                _MenuRow(
                  icon: Icons.notifications_active_outlined,
                  label: 'Stock alerts',
                  onTap: () => context.push('/stock-alerts'),
                ),
                _MenuRow(
                  icon: Icons.notifications_none,
                  label: 'Notifications',
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),

            const SizedBox(height: 16),
            const _SectionHeader('Preferences'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.brightness_6_outlined,
                  label: 'Appearance',
                  trailingText: 'Light',
                  onTap: () => context.push('/profile/appearance'),
                ),
              ],
            ),

            const SizedBox(height: 16),
            const _SectionHeader('Support and legal'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.help_outline,
                  label: 'Help center',
                  onTap: () => context.push('/help'),
                ),
                _MenuRow(
                  icon: Icons.description_outlined,
                  label: 'Terms & privacy',
                  onTap: () => context.push('/profile/terms'),
                ),
              ],
            ),

            if (isAuth) ...[
              const SizedBox(height: 16),
              _MenuGroup(
                children: [
                  _MenuRow(
                    icon: Icons.logout,
                    label: 'Log out',
                    isDanger: true,
                    onTap: () => _confirmLogout(context, ref),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Edit Profile screen wired to `PUT /me`.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).customer;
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
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(phase11RepositoryProvider)
          .updateProfile(
            name: name,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            content: Text('Profile updated.'),
          ),
        );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: 'Edit profile',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _LabeledInput(label: 'Full name', controller: _nameCtrl),
            const SizedBox(height: 12),
            _LabeledInput(label: 'Email', controller: _emailCtrl),
            const SizedBox(height: 12),
            _LabeledInput(label: 'Phone', controller: _phoneCtrl),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _busy ? null : _save,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: Text(
                  _busy ? 'Saving...' : 'Save changes',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Appearance screen matching Figma `5:14275` (`System / Light / Dark`).
/// Dark mode tokens are not yet defined in Figma (**G15**), so Light remains active.
class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  String _selected = 'Light';

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: 'Appearance',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _MenuGroup(
            children: [
              for (final option in const ['System', 'Light', 'Dark'])
                ListTile(
                  title: Text(
                    option,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: _selected == option
                      ? const Icon(Icons.check, color: AppColors.actionPrimary)
                      : null,
                  onTap: () => setState(() => _selected = option),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Dark mode color tokens are pending Figma confirmation; Light mode is active by default.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.labelVibrantSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Terms & Privacy screen matching Figma `5:14275` (live `GET /legal`,
/// `GET /account/export`, and `Delete account`).
class TermsPrivacyScreen extends ConsumerWidget {
  const TermsPrivacyScreen({super.key});

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      final data = await ref
          .read(phase11RepositoryProvider)
          .exportAccountData();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      await Clipboard.setData(ClipboardData(text: jsonStr));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            content: Text('Account data exported and copied to clipboard.'),
          ),
        );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(authControllerProvider).isAuthenticated;
    final legalAsync = ref.watch(legalPagesProvider);

    return Phase8Scaffold(
      title: 'Terms & privacy',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const _SectionHeader('Legal'),
          _MenuGroup(
            children: legalAsync.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ),
              ],
              error: (_, _) => [
                _MenuRow(
                  icon: Icons.description_outlined,
                  label: 'Terms of Service',
                  onTap: () =>
                      context.push('/legal/terms', extra: 'Terms of Service'),
                ),
                _MenuRow(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () =>
                      context.push('/legal/privacy', extra: 'Privacy Policy'),
                ),
              ],
              data: (pages) {
                if (pages.isEmpty) {
                  return [
                    _MenuRow(
                      icon: Icons.description_outlined,
                      label: 'Terms of Service',
                      onTap: () => context.push(
                        '/legal/terms',
                        extra: 'Terms of Service',
                      ),
                    ),
                    _MenuRow(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy Policy',
                      onTap: () => context.push(
                        '/legal/privacy',
                        extra: 'Privacy Policy',
                      ),
                    ),
                  ];
                }
                return [
                  for (final p in pages)
                    _MenuRow(
                      icon: Icons.description_outlined,
                      label: p.title,
                      onTap: () =>
                          context.push('/legal/${p.slug}', extra: p.title),
                    ),
                ];
              },
            ),
          ),
          if (isAuth) ...[
            const SizedBox(height: 16),
            const _SectionHeader('Your data'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.download_outlined,
                  label: 'Download my data',
                  onTap: () => _exportData(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SectionHeader('Account'),
            _MenuGroup(
              children: [
                _MenuRow(
                  icon: Icons.delete_outline,
                  label: 'Delete account',
                  isDanger: true,
                  onTap: () => context.push('/profile/delete'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 3-step Delete Account flow matching Figma `5:14275`:
/// Warning → Re-verify (OTP or Password) → `Your account has been deleted`.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  int _step = 0; // 0 warn, 1 verify, 2 deleted
  final _codeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _useOtp = true;
  bool _busy = false;
  String? _sentTo;
  String? _testCode;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(phase11RepositoryProvider)
          .sendDeleteAccountOtp();
      if (!mounted) return;
      setState(() {
        _sentTo = res.sentTo;
        _testCode = res.testCode;
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  Future<void> _verifyAndDelete() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(phase11RepositoryProvider)
          .deleteAccount(
            code: _useOtp ? _codeCtrl.text.trim() : null,
            password: _useOtp ? null : _passwordCtrl.text,
          );
      await ref.read(authControllerProvider.notifier).logout();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = 2;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 2) {
      return Phase8Scaffold(
        title: 'Account Deleted',
        body: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.successBannerBg,
                child: Icon(
                  Icons.check,
                  size: 32,
                  color: AppColors.actionPrimary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your account has been deleted',
                textAlign: TextAlign.center,
                style: AppTypography.sheetHeading,
              ),
              const SizedBox(height: 6),
              const Text(
                "We're sorry to see you go. Your data has been removed in line with our privacy policy.",
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => context.go('/welcome'),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.actionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_step == 1) {
      return Phase8Scaffold(
        title: "Confirm it's you",
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            const Text(
              'Verify your identity to permanently delete your account.',
              style: AppTypography.bodySecondary,
            ),
            const SizedBox(height: 14),
            if (_useOtp) ...[
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: _busy ? null : _sendOtp,
                  child: Text(
                    _sentTo != null
                        ? 'Resend code to $_sentTo'
                        : 'Send one-time code',
                  ),
                ),
              ),
              if (_testCode != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Test mode OTP: $_testCode',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _LabeledInput(
                label: '4-digit code',
                controller: _codeCtrl,
                maxLength: 4,
              ),
            ] else ...[
              _LabeledInput(
                label: 'Password',
                controller: _passwordCtrl,
                obscure: true,
              ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _useOtp = !_useOtp),
              child: Text(
                _useOtp ? 'Use password instead' : 'Use one-time code instead',
                style: const TextStyle(color: AppColors.actionPrimary),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _busy ? null : _verifyAndDelete,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.textDangerAccessible,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: Text(
                  _busy ? 'Deleting...' : 'Verify & delete account',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Phase8Scaffold(
      title: 'Delete account',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: Color(0xFFFDECEC),
              child: Icon(Icons.error_outline, color: Color(0xFFC62828), size: 30),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Delete your account?',
            textAlign: TextAlign.center,
            style: AppTypography.sheetHeading,
          ),
          const SizedBox(height: 6),
          const Text(
            'This action is permanent and cannot be undone.\n\n'
            '\u2022 All saved addresses and lists will be removed.\n'
            "\u2022 You can't delete your account while an order is in progress.",
            style: AppTypography.bodySecondary,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => setState(() => _step = 1),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.textDangerAccessible,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: const Text(
                'Continue to delete',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.cardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.labelVibrantSecondary,
        ),
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailingText,
    this.isDanger = false,
  });

  final IconData icon;
  final String label;
  final String? trailingText;
  final bool isDanger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isDanger
        ? AppColors.textDangerAccessible
        : AppColors.labelPrimary;
    return ListTile(
      leading: Icon(icon, size: 20, color: fg),
      title: Text(
        label,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.labelVibrantSecondary,
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, size: 18, color: isDanger ? fg : AppColors.gray2),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _LabeledInput extends StatelessWidget {
  const _LabeledInput({
    required this.label,
    required this.controller,
    this.maxLength,
    this.obscure = false,
  });

  final String label;
  final TextEditingController controller;
  final int? maxLength;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLength: maxLength,
          obscureText: obscure,
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: const Color(0xFFF2F2F7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
