import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/tuning_provider.dart';
import '../widgets/ui_kit.dart';
import 'auth_screen.dart';
import 'help_support_screen.dart';
import 'legal_terms_screen.dart';
import 'purchase_credits_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TuningProvider>().fetchHistory();
    });
  }

  void _showEditProfileDialog(BuildContext context, AuthProvider auth) {
    final nameCtrl = TextEditingController(text: auth.currentUser?.displayName ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Display Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final success = await auth.updateProfile(
                displayName: nameCtrl.text.isNotEmpty ? nameCtrl.text : null,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Profile updated successfully!' : (auth.errorMessage ?? 'Update failed.')),
                    backgroundColor: success ? TuneAITheme.success : TuneAITheme.danger,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthProvider auth) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final success = await auth.updateProfile(
                currentPassword: currentPassCtrl.text,
                newPassword: newPassCtrl.text,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Password updated successfully!' : (auth.errorMessage ?? 'Update failed.')),
                    backgroundColor: success ? TuneAITheme.success : TuneAITheme.danger,
                  ),
                );
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This will permanently delete your TuneAI account, garage vehicles, generated concepts, and credit balance. This action cannot be reversed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TuneAITheme.danger),
            onPressed: () async {
              final deleted = await auth.deleteAccount();
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (deleted && context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final credits = context.watch<CreditsProvider>();
    final garage = context.watch<GarageProvider>();
    final tuning = context.watch<TuningProvider>();
    final user = auth.currentUser;

    final carCount = garage.projects.where((p) => !p.isArchived).length;
    final designCount = tuning.history.where((h) => h.isCompleted).length;
    final creditBalance = user?.availableCredits ?? credits.balance;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text('Profile', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      TuneAITheme.primary,
                      TuneAITheme.primary.withValues(alpha: 0.75),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: TuneAITheme.softShadow,
                ),
                child: Center(
                  child: Text(
                    (user?.displayName.isNotEmpty ?? false) ? user!.displayName[0].toUpperCase() : 'T',
                    style: GoogleFonts.outfit(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      user?.displayName ?? 'Tuner',
                      style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w800),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (user?.role == 'Admin') ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: TuneAITheme.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'ADMIN',
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _StatTile(label: 'Cars', value: '$carCount'),
              const SizedBox(width: 12),
              _StatTile(label: 'Designs', value: '$designCount'),
              const SizedBox(width: 12),
              _StatTile(
                label: 'Credits',
                value: '$creditBalance',
                highlight: true,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 28),
          MenuTile(
            icon: Icons.person_outline_rounded,
            title: 'Edit Profile',
            onTap: () => _showEditProfileDialog(context, auth),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.lock_outline_rounded,
            title: 'Change Password',
            onTap: () => _showChangePasswordDialog(context, auth),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.settings_outlined,
            title: 'Account Settings',
            subtitle: 'Preferences and API configuration',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.help_outline_rounded,
            title: 'Help',
            subtitle: 'FAQ and support',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.shield_outlined,
            title: 'Legal',
            subtitle: 'Terms and privacy',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LegalTermsScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.bolt_rounded,
            title: 'Buy Credits',
            subtitle: 'Top up tuning renders',
            iconColor: TuneAITheme.creditGold,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen())),
          ),
          const SizedBox(height: 20),
          MenuTile(
            icon: Icons.logout_rounded,
            title: 'Logout',
            onTap: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.delete_forever_outlined,
            title: 'Delete Account',
            iconColor: TuneAITheme.danger,
            titleColor: TuneAITheme.danger,
            onTap: () => _confirmDeleteAccount(context, auth),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final VoidCallback? onTap;

  const _StatTile({
    required this.label,
    required this.value,
    this.highlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        color: highlight ? TuneAITheme.primarySoft : TuneAITheme.surface,
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: highlight ? TuneAITheme.primary : TuneAITheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: TuneAITheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
