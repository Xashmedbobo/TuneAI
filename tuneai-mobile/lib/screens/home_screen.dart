import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/notifications_provider.dart';
import 'credit_history_screen.dart';
import 'garage_screen.dart';
import 'generation_history_screen.dart';
import 'image_picker_screen.dart';
import 'profile_screen.dart';
import 'purchase_credits_screen.dart';
import 'tuning_studio_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentBottomNavIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GarageProvider>().fetchProjects();
      context.read<CreditsProvider>().fetchBalance();
      context.read<NotificationsProvider>().fetchNotifications();
    });
  }

  void _showAddProjectDialog() {
    final titleCtrl = TextEditingController();
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final yearCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Add Vehicle to Garage'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Project Name', hintText: 'e.g. Midnight Supra'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeCtrl,
                decoration: const InputDecoration(labelText: 'Make', hintText: 'e.g. Toyota'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: modelCtrl,
                decoration: const InputDecoration(labelText: 'Model', hintText: 'e.g. GR Supra'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Year', hintText: 'e.g. 2024'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL', style: TextStyle(color: TuneAITheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.isNotEmpty && makeCtrl.text.isNotEmpty && modelCtrl.text.isNotEmpty) {
                final garage = context.read<GarageProvider>();
                final navigator = Navigator.of(context);
                final dialogNav = Navigator.of(ctx);

                final created = await garage.createProject(
                  title: titleCtrl.text,
                  make: makeCtrl.text,
                  model: modelCtrl.text,
                  year: int.tryParse(yearCtrl.text),
                );

                dialogNav.pop();

                if (created != null && mounted) {
                  navigator.push(
                    MaterialPageRoute(builder: (_) => ImagePickerScreen(project: created)),
                  );
                }
              }
            },
            child: const Text('ADD & UPLOAD PHOTO'),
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
    final notifications = context.watch<NotificationsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.speed, color: TuneAITheme.accentCyan),
            const SizedBox(width: 8),
            Text(TuneAIConstants.appName),
          ],
        ),
        actions: [
          // Credit Pill Button
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceElevated,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TuneAITheme.accentAmber.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt, color: TuneAITheme.accentAmber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${auth.currentUser?.availableCredits ?? credits.balance} CR',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: TuneAITheme.accentAmber),
                  ),
                ],
              ),
            ),
          ),

          // Notification icon
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.notifications_none),
                if (notifications.unreadCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(
                        '${notifications.unreadCount}',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              _showNotificationsModal(context, notifications);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: TuneAITheme.accentCyan,
        onRefresh: () async {
          await Future.wait([
            garage.fetchProjects(),
            credits.fetchBalance(),
            notifications.fetchNotifications(),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Studio Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E2838), Color(0xFF12141A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: TuneAITheme.accentCyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.4)),
                        ),
                        child: const Text('AI IMAGE-TO-IMAGE', style: TextStyle(color: TuneAITheme.accentCyan, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const Spacer(),
                      const Icon(Icons.auto_awesome, color: TuneAITheme.accentCyan, size: 20),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Render Your Dream Build',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Select a vehicle, apply aerodynamics, widebody stance, and let the AI generate high-resolution concept art.',
                    style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (garage.projects.isEmpty) {
                              _showAddProjectDialog();
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => TuningStudioScreen(project: garage.projects.first)),
                              );
                            }
                          },
                          icon: const Icon(Icons.flash_on, size: 18),
                          label: const Text('LAUNCH STUDIO'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF3A4456)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _showAddProjectDialog,
                        child: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Quick Navigation Hub
            Row(
              children: [
                _buildQuickActionTile(
                  icon: Icons.garage,
                  label: 'My Garage',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GarageScreen())),
                ),
                const SizedBox(width: 12),
                _buildQuickActionTile(
                  icon: Icons.history,
                  label: 'History',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GenerationHistoryScreen())),
                ),
                const SizedBox(width: 12),
                _buildQuickActionTile(
                  icon: Icons.receipt_long,
                  label: 'Credits',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreditHistoryScreen())),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Active Garage Cars
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Active Vehicles',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GarageScreen())),
                  child: const Text('VIEW ALL', style: TextStyle(color: TuneAITheme.accentCyan, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (garage.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: CircularProgressIndicator(color: TuneAITheme.accentCyan),
                ),
              )
            else if (garage.projects.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  child: Column(
                    children: [
                      const Icon(Icons.directions_car_filled_outlined, size: 48, color: TuneAITheme.textSecondary),
                      const SizedBox(height: 12),
                      const Text('Your garage is empty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 6),
                      const Text(
                        'Add your first car to photograph it and generate AI tuned versions.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _showAddProjectDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('ADD VEHICLE'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...garage.projects.take(4).map(
                    (p) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: TuneAITheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.hasOriginalImage ? TuneAITheme.accentCyan : Colors.transparent),
                          ),
                          child: Icon(
                            p.hasOriginalImage ? Icons.image : Icons.directions_car,
                            color: p.hasOriginalImage ? TuneAITheme.accentCyan : TuneAITheme.textSecondary,
                          ),
                        ),
                        title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(p.displayName, style: const TextStyle(color: TuneAITheme.textSecondary)),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => TuningStudioScreen(project: p)),
                            );
                          },
                          child: const Text('TUNE', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentBottomNavIndex,
        backgroundColor: TuneAITheme.surfaceDark,
        selectedItemColor: TuneAITheme.accentCyan,
        unselectedItemColor: TuneAITheme.textSecondary,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() => _currentBottomNavIndex = index);
          if (index == 1) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GarageScreen()));
          } else if (index == 2) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GenerationHistoryScreen()));
          } else if (index == 3) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.garage_outlined), activeIcon: Icon(Icons.garage), label: 'Garage'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_motion), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile({required IconData icon, required String label, required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: TuneAITheme.surfaceDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2C3240)),
          ),
          child: Column(
            children: [
              Icon(icon, color: TuneAITheme.accentCyan, size: 24),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotificationsModal(BuildContext context, NotificationsProvider notifications) {
    showModalBottomSheet(
      context: context,
      backgroundColor: TuneAITheme.surfaceDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: notifications.notifications.isEmpty
                  ? const Center(child: Text('No notifications yet.', style: TextStyle(color: TuneAITheme.textSecondary)))
                  : ListView.builder(
                      itemCount: notifications.notifications.length,
                      itemBuilder: (c, idx) {
                        final n = notifications.notifications[idx];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            n.type == 'GenerationCompleted' ? Icons.check_circle : Icons.info_outline,
                            color: TuneAITheme.accentCyan,
                          ),
                          title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(n.message, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                          trailing: n.isRead
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.mark_email_read, size: 18),
                                  onPressed: () => notifications.markAsRead(n.id),
                                ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
