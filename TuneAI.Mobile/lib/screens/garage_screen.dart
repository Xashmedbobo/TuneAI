import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';
import '../providers/garage_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../widgets/authenticated_image.dart';
import '../widgets/offline_banner.dart';
import '../widgets/ui_kit.dart';
import 'image_picker_screen.dart';
import 'project_detail_screen.dart';
import 'tuning_studio_screen.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GarageProvider>().fetchProjects();
      context.read<TuningProvider>().fetchHistory();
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
            child: Text(l10n.t('createVehicle')),
          ),
        ],
      );
      },
    );
  }

  int _designCount(String projectId, List<GenerationRequest> history) {
    return history.where((h) => h.carProjectId == projectId && h.isCompleted).length;
  }

  Future<void> _confirmDelete(CarProject project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dialogL10n = ctx.l10n;
        return AlertDialog(
        title: Text(dialogL10n.t('deleteVehicleQuestion')),
        content: Text(dialogL10n.t('removeFromGarageConfirm', {'title': project.title})),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(dialogL10n.t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TuneAITheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(dialogL10n.t('delete')),
          ),
        ],
      );
      },
    );
    if (confirmed == true && mounted) {
      await context.read<GarageProvider>().deleteProject(project.id);
    }
  }

  Future<void> _toggleArchive(CarProject project) async {
    await context.read<GarageProvider>().updateProject(
          project.id,
          isArchived: !project.isArchived,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final garage = context.watch<GarageProvider>();
    final tuning = context.watch<TuningProvider>();
    final apiService = context.read<ApiService>();

    final filteredProjects = garage.projects.where((p) => p.isArchived == _showArchived).toList();
    final activeCount = garage.projects.where((p) => !p.isArchived).length;
    final archivedCount = garage.projects.where((p) => p.isArchived).length;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(l10n.t('myGarage'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: Text(l10n.t('activeCount', {'count': '$activeCount'})),
                  selected: !_showArchived,
                  onSelected: (val) {
                    if (val) setState(() => _showArchived = false);
                  },
                  selectedColor: TuneAITheme.primarySoft,
                  checkmarkColor: TuneAITheme.primary,
                  labelStyle: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    color: !_showArchived ? TuneAITheme.primary : TuneAITheme.textSecondary,
                  ),
                ),
                FilterChip(
                  label: Text(l10n.t('archivedCount', {'count': '$archivedCount'})),
                  selected: _showArchived,
                  onSelected: (val) {
                    if (val) setState(() => _showArchived = true);
                  },
                  selectedColor: TuneAITheme.primarySoft,
                  checkmarkColor: TuneAITheme.primary,
                  labelStyle: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    color: _showArchived ? TuneAITheme.primary : TuneAITheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: TuneAITheme.primary,
              onRefresh: () async {
                await Future.wait([
                  garage.fetchProjects(),
                  tuning.fetchHistory(),
                ]);
              },
              child: garage.isLoading && filteredProjects.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : garage.errorMessage != null && filteredProjects.isEmpty
                      ? EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: l10n.t('couldNotLoadGarage'),
                          subtitle: l10n.maybeTranslate(garage.errorMessage),
                          action: PrimaryButton(
                            label: l10n.t('retry'),
                            icon: Icons.refresh_rounded,
                            expanded: false,
                            onPressed: () => garage.fetchProjects(),
                          ),
                        )
                      : filteredProjects.isEmpty
                          ? EmptyState(
                              icon: Icons.directions_car_outlined,
                              title: _showArchived ? l10n.t('noArchivedVehicles') : l10n.t('noActiveVehicles'),
                              subtitle: _showArchived
                                  ? l10n.t('archivedBuildsAppearHere')
                                  : l10n.t('addCarToStartDesigns'),
                              action: !_showArchived
                                  ? PrimaryButton(
                                      label: l10n.t('addVehicle'),
                                      icon: Icons.add_rounded,
                                      expanded: false,
                                      onPressed: _showAddProjectDialog,
                                    )
                                  : null,
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.68,
                              ),
                              itemCount: filteredProjects.length + (!_showArchived ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (!_showArchived && index == filteredProjects.length) {
                                  return _AddNewCarCard(onTap: _showAddProjectDialog);
                                }
                                final project = filteredProjects[index];
                                return _GarageProjectCard(
                                  project: project,
                                  designCount: _designCount(project.id, tuning.history),
                                  apiService: apiService,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProjectDetailScreen(project: project),
                                      ),
                                    );
                                  },
                                  onStudio: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TuningStudioScreen(project: project),
                                      ),
                                    );
                                  },
                                  onUpload: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ImagePickerScreen(project: project),
                                      ),
                                    );
                                  },
                                  onArchive: () => _toggleArchive(project),
                                  onDelete: () => _confirmDelete(project),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GarageProjectCard extends StatelessWidget {
  final CarProject project;
  final int designCount;
  final ApiService apiService;
  final VoidCallback onTap;
  final VoidCallback onStudio;
  final VoidCallback onUpload;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  const _GarageProjectCard({
    required this.project,
    required this.designCount,
    required this.apiService,
    required this.onTap,
    required this.onStudio,
    required this.onUpload,
    required this.onArchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SoftCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  child: project.hasOriginalImage
                      ? AuthenticatedImage(
                          imageUrl: apiService.getProjectImageThumbUrl(project.id),
                          fit: BoxFit.cover,
                          fallbackLabel: l10n.t('fallbackLabelVehicle'),
                        )
                      : Material(
                          color: TuneAITheme.surfaceMuted,
                          child: InkWell(
                            onTap: onUpload,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, color: TuneAITheme.textTertiary, size: 32),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.t('addPhoto'),
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    color: TuneAITheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.more_horiz_rounded, size: 18),
                    ),
                    onSelected: (value) {
                      switch (value) {
                        case 'studio':
                          onStudio();
                          break;
                        case 'upload':
                          onUpload();
                          break;
                        case 'archive':
                          onArchive();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(value: 'studio', child: Text(l10n.t('openStudio'))),
                      PopupMenuItem(value: 'upload', child: Text(l10n.t('uploadPhoto'))),
                      PopupMenuItem(
                        value: 'archive',
                        child: Text(project.isArchived ? l10n.t('unarchive') : l10n.t('archive')),
                      ),
                      PopupMenuItem(value: 'delete', child: Text(l10n.t('delete'))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  project.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontSize: 11, color: TuneAITheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 14, color: TuneAITheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      l10n.t('designCount', {'count': '$designCount'}),
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: TuneAITheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddNewCarCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AddNewCarCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TuneAITheme.primary.withValues(alpha: 0.45), width: 1.5),
            color: TuneAITheme.primarySoft.withValues(alpha: 0.35),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: TuneAITheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: TuneAITheme.primary.withValues(alpha: 0.3)),
                ),
                child: const Icon(Icons.add_rounded, color: TuneAITheme.primary, size: 28),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  l10n.t('addNewCar'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: TuneAITheme.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
