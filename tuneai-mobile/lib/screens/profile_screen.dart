import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import 'auth_screen.dart';
import 'help_support_screen.dart';
import 'legal_terms_screen.dart';
import 'purchase_credits_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showEditProfileDialog(BuildContext context, AuthProvider auth) {
    final nameCtrl = TextEditingController(text: auth.currentUser?.displayName ?? '');
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Update Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Display Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: currentPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current Password (if changing password)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              final success = await auth.updateProfile(
                displayName: nameCtrl.text.isNotEmpty ? nameCtrl.text : null,
                currentPassword: currentPassCtrl.text.isNotEmpty ? currentPassCtrl.text : null,
                newPassword: newPassCtrl.text.isNotEmpty ? newPassCtrl.text : null,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'Profile updated successfully!' : (auth.errorMessage ?? 'Update failed.')),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Delete Account?'),
        content: const Text(
          'This will permanently delete your TuneAI account, garage vehicles, generated concepts, and credit balance. This action cannot be reversed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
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
            child: const Text('DELETE PERMANENTLY', style: TextStyle(color: Colors.white)),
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
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          // User Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: TuneAITheme.surfaceDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF2C3240)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  child: Text(
                    (user?.displayName.isNotEmpty ?? false) ? user!.displayName[0].toUpperCase() : 'T',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: TuneAITheme.accentCyan),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user?.displayName ?? 'Tuner',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (user?.role == 'Admin')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('ADMIN', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: TuneAITheme.accentCyan),
                  onPressed: () => _showEditProfileDialog(context, auth),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // User Quick Stats
          Row(
            children: [
              _buildStatBox('CREDITS', '${user?.availableCredits ?? credits.balance}', TuneAITheme.accentAmber, () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()));
              }),
              const SizedBox(width: 12),
              _buildStatBox('VEHICLES', '${garage.projects.length}', TuneAITheme.accentCyan, null),
            ],
          ),
          const SizedBox(height: 28),

          // Navigation list
          _buildMenuTile(
            icon: Icons.bolt,
            title: 'Purchase Credits',
            subtitle: 'Add tuning render credits to your account',
            color: TuneAITheme.accentAmber,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen())),
          ),
          _buildMenuTile(
            icon: Icons.settings,
            title: 'Settings & API Configuration',
            subtitle: 'Theme, backend endpoints, and preferences',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          _buildMenuTile(
            icon: Icons.help_outline,
            title: 'Help & Support',
            subtitle: 'FAQ, prompt guides, and customer care',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
          ),
          _buildMenuTile(
            icon: Icons.shield_outlined,
            title: 'Privacy Policy & Terms',
            subtitle: 'Terms of service and data safety',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LegalTermsScreen())),
          ),
          const SizedBox(height: 20),

          // Logout and Delete Account
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white70),
            title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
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
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
            title: const Text('Delete Account', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            onTap: () => _confirmDeleteAccount(context, auth),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(String label, String value, Color color, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: TuneAITheme.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Color color = TuneAITheme.accentCyan,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, color: TuneAITheme.textSecondary),
        onTap: onTap,
      ),
    );
  }
}
