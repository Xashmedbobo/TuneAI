import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../models/tuning_style.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../l10n/app_localizations.dart';
import '../widgets/authenticated_image.dart';
import '../widgets/offline_banner.dart';
import '../widgets/ui_kit.dart';
import 'garage_screen.dart';
import 'generation_history_screen.dart';
import 'image_picker_screen.dart';
import 'profile_screen.dart';
import 'project_detail_screen.dart';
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
      builder: (ctx) {
        final l10n = ctx.l10n;
        return AlertDialog(
        title: Text(l10n.t('addVehicleToGarage')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.t('projectName'),
                  hintText: l10n.t('hintProjectName'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeCtrl,
                decoration: InputDecoration(
                  labelText: l10n.t('make'),
                  hintText: l10n.t('hintMake'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: modelCtrl,
                decoration: InputDecoration(
                  labelText: l10n.t('model'),
                  hintText: l10n.t('hintModel'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.t('year'),
                  hintText: l10n.t('hintYear'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.t('cancel')),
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
            child: Text(l10n.t('addAndUploadPhoto')),
          ),
        ],
      );
      },
    );
  }

  void _openTuningStudio(GarageProvider garage) {
    if (garage.projects.isEmpty) {
      _showAddProjectDialog();
      return;
    }
    final active = garage.projects.where((p) => !p.isArchived).toList();
    final project = active.isNotEmpty ? active.first : garage.projects.first;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TuningStudioScreen(project: project)),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == 0) {
      setState(() => _currentBottomNavIndex = 0);
      return;
    }
    if (index == 2) {
      _showAddProjectDialog();
      return;
    }

    setState(() => _currentBottomNavIndex = index);

    Future<void> route;
    switch (index) {
      case 1:
        route = Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GarageScreen()));
        break;
      case 3:
        route = Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GenerationHistoryScreen()));
        break;
      case 4:
        route = Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
        break;
      default:
        return;
    }

    route.then((_) {
      if (mounted) setState(() => _currentBottomNavIndex = 0);
    });
  }

  String _greetingName(AuthProvider auth, AppLocalizations l10n) {
    final name = auth.currentUser?.displayName.trim();
    if (name != null && name.isNotEmpty) return name.split(' ').first;
    return l10n.t('defaultGreetingName');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthProvider>();
    final credits = context.watch<CreditsProvider>();
    final garage = context.watch<GarageProvider>();
    final notifications = context.watch<NotificationsProvider>();
    final apiService = context.read<ApiService>();
    final creditBalance = auth.currentUser?.availableCredits ?? credits.balance;
    final activeProjects = garage.projects.where((p) => !p.isArchived).toList();

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      body: OfflineAwareBody(
        child: SafeArea(
          top: false,
          child: RefreshIndicator(
          color: TuneAITheme.primary,
          onRefresh: () async {
            await Future.wait([
              garage.fetchProjects(),
              credits.fetchBalance(),
              notifications.fetchNotifications(),
            ]);
            if (!context.mounted) return;
            context.read<AuthProvider>().updateCreditsLocally(credits.balance);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            children: [
              Row(
                children: [
                  const TuneLogoMark(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('hiGreeting', {'name': _greetingName(auth, l10n)}),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: TuneAITheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          TuneAIConstants.appName,
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: TuneAITheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: CreditPill(
                        credits: creditBalance,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                          );
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showNotificationsModal(context, notifications),
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(Icons.notifications_none_rounded, color: TuneAITheme.textPrimary),
                        if (notifications.unreadCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: TuneAITheme.danger,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                              child: Text(
                                '${notifications.unreadCount}',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GradientHeroBanner(
                title: l10n.t('transformYourCarWithAi'),
                subtitle: l10n.t('homeHeroSubtitle'),
                trailing: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.tune_rounded,
                      label: l10n.t('tuningStudio'),
                      color: TuneAITheme.primary,
                      onTap: () => _openTuningStudio(garage),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.garage_rounded,
                      label: l10n.t('myGarage'),
                      color: TuneAITheme.primaryDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const GarageScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SectionTitle(title: l10n.t('popularStyles')),
              const SizedBox(height: 12),
              Consumer<TuningProvider>(
                builder: (context, tuning, _) {
                  final popular = tuning.styles.isNotEmpty
                      ? tuning.styles.take(4).toList()
                      : TuneAIConstants.styleCatalog
                          .take(4)
                          .map(
                            (e) => TuningStyle(
                              id: e['id']!,
                              name: e['name']!,
                              description: e['desc'] ?? '',
                              category: e['tag'] ?? '',
                              promptEnhancement: e['desc'] ?? '',
                            ),
                          )
                          .toList();
                  return SizedBox(
                    height: 118,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: popular.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final style = popular[index];
                        final styleL10n = context.l10n;
                        final tag = style.category.isNotEmpty ? style.category : 'Custom';
                        return _StyleCard(
                          name: styleL10n.maybeTranslate(style.name),
                          tag: styleL10n.maybeTranslate(tag),
                          onTap: () {
                            tuning.setStyle(style);
                            _openTuningStudio(garage);
                          },
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              SectionTitle(
                title: l10n.t('activeVehicles'),
                actionLabel: l10n.t('viewAll'),
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GarageScreen()),
                  );
                },
              ),
              const SizedBox(height: 12),
              if (garage.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (activeProjects.isEmpty)
                EmptyState(
                  icon: Icons.directions_car_filled_outlined,
                  title: l10n.t('garageEmptyTitle'),
                  subtitle: l10n.t('garageEmptySubtitle'),
                  action: PrimaryButton(
                    label: l10n.t('addVehicle'),
                    icon: Icons.add_rounded,
                    expanded: false,
                    onPressed: _showAddProjectDialog,
                  ),
                )
              else
                ...activeProjects.take(4).map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ActiveVehicleCard(
                        project: p,
                        apiService: apiService,
                        onOpen: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ProjectDetailScreen(project: p)),
                          );
                        },
                        onTune: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => TuningStudioScreen(project: p)),
                          );
                        },
                      ),
                    )),
            ],
          ),
        ),
        ),
      ),
      bottomNavigationBar: TuneBottomNav(
        currentIndex: _currentBottomNavIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }

  void _showNotificationsModal(BuildContext context, NotificationsProvider notifications) {
    showModalBottomSheet(
      context: context,
      backgroundColor: TuneAITheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final l10n = ctx.l10n;
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: TuneAITheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.t('notifications'),
                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.45,
                child: notifications.notifications.isEmpty
                    ? Center(
                        child: Text(
                          l10n.t('noNotificationsYet'),
                          style: GoogleFonts.outfit(color: TuneAITheme.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: notifications.notifications.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (c, idx) {
                          final n = notifications.notifications[idx];
                          final itemL10n = c.l10n;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: TuneAITheme.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                n.type == 'GenerationCompleted'
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline_rounded,
                                color: TuneAITheme.primary,
                              ),
                            ),
                            title: Text(
                              itemL10n.maybeTranslate(n.title),
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            subtitle: Text(
                              itemL10n.maybeTranslate(n.message),
                              style: GoogleFonts.outfit(
                                color: TuneAITheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            trailing: n.isRead
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.mark_email_read_outlined, size: 20),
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
      },
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: TuneAITheme.textTertiary),
        ],
      ),
    );
  }
}

class _StyleCard extends StatelessWidget {
  final String name;
  final String tag;
  final VoidCallback onTap;

  const _StyleCard({required this.name, required this.tag, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      color: TuneAITheme.surface,
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: TuneAITheme.primarySoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: TuneAITheme.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tag,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: TuneAITheme.textSecondary,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveVehicleCard extends StatelessWidget {
  final CarProject project;
  final ApiService apiService;
  final VoidCallback onOpen;
  final VoidCallback onTune;

  const _ActiveVehicleCard({
    required this.project,
    required this.apiService,
    required this.onOpen,
    required this.onTune,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SoftCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 64,
              height: 64,
              child: project.hasOriginalImage
                  ? AuthenticatedImage(
                      imageUrl: apiService.getProjectImageThumbUrl(project.id),
                      fit: BoxFit.cover,
                      fallbackLabel: l10n.t('fallbackLabelCar'),
                    )
                  : ColoredBox(
                      color: TuneAITheme.surfaceMuted,
                      child: Icon(Icons.directions_car_rounded, color: TuneAITheme.textTertiary),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  project.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onTune,
            child: Text(l10n.t('tune')),
          ),
        ],
      ),
    );
  }
}
