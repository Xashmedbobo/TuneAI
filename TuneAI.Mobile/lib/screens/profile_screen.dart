import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/tuning_provider.dart';
import '../widgets/ui_kit.dart';
import 'auth_screen.dart';
import 'help_support_screen.dart';
import 'legal_terms_screen.dart';
import 'credit_history_screen.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final tuning = context.read<TuningProvider>();
      final credits = context.read<CreditsProvider>();
      final auth = context.read<AuthProvider>();
      await Future.wait([
        tuning.fetchHistory(),
        credits.fetchBalance(),
      ]);
      if (!mounted) return;
      auth.updateCreditsLocally(credits.balance);
    });
  }

  void _showEditProfileDialog(BuildContext context, AuthProvider auth) {
    final l10n = context.l10n;
    final nameCtrl = TextEditingController(text: auth.currentUser?.displayName ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('editProfile')),
        content: TextField(
          controller: nameCtrl,
          decoration: InputDecoration(labelText: l10n.t('displayName')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.cancel)),
          ElevatedButton(
            onPressed: () async {
              final success = await auth.updateProfile(
                displayName: nameCtrl.text.isNotEmpty ? nameCtrl.text : null,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? l10n.t('profileUpdatedSuccess')
                          : (auth.errorMessage != null
                              ? l10n.maybeTranslate(auth.errorMessage)
                              : l10n.t('updateFailed')),
                    ),
                    backgroundColor: success ? TuneAITheme.success : TuneAITheme.danger,
                  ),
                );
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthProvider auth) {
    final l10n = context.l10n;
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('changePassword')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentPassCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.t('currentPassword')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPassCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.t('newPassword')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.cancel)),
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
                    content: Text(
                      success
                          ? l10n.t('passwordUpdatedSuccess')
                          : (auth.errorMessage != null
                              ? l10n.maybeTranslate(auth.errorMessage)
                              : l10n.t('updateFailed')),
                    ),
                    backgroundColor: success ? TuneAITheme.success : TuneAITheme.danger,
                  ),
                );
              }
            },
            child: Text(l10n.t('update')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AuthProvider auth) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('deleteAccountTitle')),
        content: Text(l10n.t('deleteAccountBody')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TuneAITheme.danger),
            onPressed: () async {
              final deleted = await auth.deleteAccount();
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (!context.mounted) return;
              if (deleted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      auth.errorMessage != null
                          ? l10n.maybeTranslate(auth.errorMessage)
                          : l10n.t('deleteAccountFailed'),
                    ),
                    backgroundColor: TuneAITheme.danger,
                  ),
                );
              }
            },
            child: Text(l10n.t('deletePermanently')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
        title: Text(l10n.t('profile'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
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
                      user?.displayName ?? l10n.t('defaultGreetingName'),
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
                        l10n.t('adminBadge'),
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
              _StatTile(label: l10n.t('statCars'), value: '$carCount'),
              const SizedBox(width: 12),
              _StatTile(label: l10n.t('statDesigns'), value: '$designCount'),
              const SizedBox(width: 12),
              _StatTile(
                label: l10n.t('statCredits'),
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
            title: l10n.t('editProfile'),
            onTap: () => _showEditProfileDialog(context, auth),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.lock_outline_rounded,
            title: l10n.t('changePassword'),
            onTap: () => _showChangePasswordDialog(context, auth),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.settings_outlined,
            title: l10n.t('accountSettings'),
            subtitle: l10n.t('accountSettingsSubtitle'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.help_outline_rounded,
            title: l10n.t('help'),
            subtitle: l10n.t('helpSubtitle'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.shield_outlined,
            title: l10n.t('legal'),
            subtitle: l10n.t('legalSubtitle'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LegalTermsScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.bolt_rounded,
            title: l10n.t('buyCredits'),
            subtitle: l10n.t('buyCreditsSubtitle'),
            iconColor: TuneAITheme.creditGold,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen())),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.receipt_long_rounded,
            title: l10n.t('creditsAndHistory'),
            subtitle: l10n.t('creditsHistorySubtitle'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreditHistoryScreen())),
          ),
          const SizedBox(height: 20),
          MenuTile(
            icon: Icons.logout_rounded,
            title: l10n.t('logout'),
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
            title: l10n.t('deleteAccount'),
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
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: highlight ? TuneAITheme.primary : TuneAITheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 11,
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
