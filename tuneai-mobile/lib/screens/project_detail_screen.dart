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
import '../widgets/ui_kit.dart';
import 'generated_result_screen.dart';
import 'image_picker_screen.dart';
import 'tuning_studio_screen.dart';

class ProjectDetailScreen extends StatefulWidget {
  final CarProject project;

  const ProjectDetailScreen({super.key, required this.project});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TuningProvider>().fetchHistory();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showEditDialog(BuildContext context, CarProject project) {
    final titleCtrl = TextEditingController(text: project.title);
    final makeCtrl = TextEditingController(text: project.make);
    final modelCtrl = TextEditingController(text: project.model);
    final yearCtrl = TextEditingController(text: project.year?.toString() ?? '');
    final notesCtrl = TextEditingController(text: project.notes ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        final l10n = ctx.l10n;
        return AlertDialog(
        title: Text(l10n.t('editVehicleDetails')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: l10n.t('projectName')),
              ),
              const SizedBox(height: 10),
              TextField(controller: makeCtrl, decoration: InputDecoration(labelText: l10n.t('make'))),
              const SizedBox(height: 10),
              TextField(controller: modelCtrl, decoration: InputDecoration(labelText: l10n.t('model'))),
              const SizedBox(height: 10),
              TextField(
                controller: yearCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.t('year')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.t('buildNotes')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.t('cancel'))),
          ElevatedButton(
            onPressed: () async {
              await context.read<GarageProvider>().updateProject(
                    project.id,
                    title: titleCtrl.text,
                    make: makeCtrl.text,
                    model: modelCtrl.text,
                    year: int.tryParse(yearCtrl.text),
                    notes: notesCtrl.text,
                  );
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: Text(l10n.t('saveChanges')),
          ),
        ],
      );
      },
    );
  }

  void _confirmDelete(BuildContext context, CarProject project) {
    showDialog(
      context: context,
      builder: (ctx) {
        final l10n = ctx.l10n;
        return AlertDialog(
        title: Text(l10n.t('deleteVehicleTitle')),
        content: Text(
          l10n.t('removeVehicleConfirm', {'title': project.title}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: TuneAITheme.danger),
            onPressed: () async {
              await context.read<GarageProvider>().deleteProject(project.id);
              if (context.mounted) {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              }
            },
            child: Text(l10n.t('deleteVehicle')),
          ),
        ],
      );
      },
    );
  }

  List<GenerationRequest> _projectDesigns(List<GenerationRequest> history, String projectId) {
    return history.where((h) => h.carProjectId == projectId).toList()
      ..sort((a, b) => b.createdAtUtc.compareTo(a.createdAtUtc));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final apiService = context.read<ApiService>();
    final garage = context.watch<GarageProvider>();
    final tuning = context.watch<TuningProvider>();

    final currentProject = garage.projects.firstWhere(
      (p) => p.id == widget.project.id,
      orElse: () => widget.project,
    );
    final designs = _projectDesigns(tuning.history, currentProject.id);

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: TuneAITheme.background,
            foregroundColor: TuneAITheme.textPrimary,
            title: Text(
              currentProject.title,
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  currentProject.hasOriginalImage
                      ? AuthenticatedImage(
                          imageUrl: apiService.getProjectImageUrl(currentProject.id),
                          fit: BoxFit.cover,
                          fallbackLabel: l10n.t('fallbackLabelVehicle'),
                        )
                      : Container(
                          color: TuneAITheme.surfaceMuted,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.directions_car_rounded, size: 56, color: TuneAITheme.textTertiary),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ImagePickerScreen(project: currentProject),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.add_a_photo_outlined),
                                label: Text(l10n.t('uploadVehiclePhoto')),
                              ),
                            ],
                          ),
                        ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentProject.displayName,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentProject.title,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            Container(
              color: TuneAITheme.surface,
              child: TabBar(
                controller: _tabController,
                labelColor: TuneAITheme.primary,
                unselectedLabelColor: TuneAITheme.textSecondary,
                indicatorColor: TuneAITheme.primary,
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14),
                unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                tabs: [
                  Tab(text: l10n.t('designsTab', {'count': '${designs.length}'})),
                  Tab(text: l10n.t('detailsTab')),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _DesignsTab(
                    project: currentProject,
                    designs: designs,
                    apiService: apiService,
                    tuningLoading: tuning.isLoadingHistory,
                    onOpenStudio: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TuningStudioScreen(project: currentProject),
                        ),
                      );
                    },
                  ),
                  _DetailsTab(project: currentProject),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: TuneAITheme.surface,
                border: Border(top: BorderSide(color: TuneAITheme.border)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 360;
                    return Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _showEditDialog(context, currentProject),
                            child: narrow
                                ? const Icon(Icons.edit_outlined, size: 18)
                                : Text(l10n.t('edit'), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: TuneAITheme.danger),
                            onPressed: () => _confirmDelete(context, currentProject),
                            child: narrow
                                ? const Icon(Icons.delete_outline_rounded, size: 18)
                                : Text(l10n.t('delete'), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => TuningStudioScreen(project: currentProject),
                                ),
                              );
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.tune_rounded, size: 18),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.t('openStudioTitle'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesignsTab extends StatelessWidget {
  final CarProject project;
  final List<GenerationRequest> designs;
  final ApiService apiService;
  final bool tuningLoading;
  final VoidCallback onOpenStudio;

  const _DesignsTab({
    required this.project,
    required this.designs,
    required this.apiService,
    required this.tuningLoading,
    required this.onOpenStudio,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (tuningLoading && designs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (designs.isEmpty) {
      return EmptyState(
        icon: Icons.auto_awesome_outlined,
        title: l10n.t('noDesignsYet'),
        subtitle: l10n.t('noDesignsSubtitle'),
        action: PrimaryButton(
          label: l10n.t('openStudio'),
          icon: Icons.tune_rounded,
          expanded: false,
          onPressed: onOpenStudio,
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: designs.length,
      itemBuilder: (context, index) {
        final item = designs[index];
        final hasImage = item.isCompleted && item.generatedImageIds.isNotEmpty;
        final imageId = hasImage ? item.generatedImageIds.first : null;

        return SoftCard(
          padding: EdgeInsets.zero,
          onTap: hasImage
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GeneratedResultScreen(
                        project: project,
                        request: item,
                        imageId: imageId!,
                      ),
                    ),
                  );
                }
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  child: hasImage
                      ? AuthenticatedImage(
                          imageUrl: apiService.getGeneratedImageThumbUrl(imageId!),
                          fit: BoxFit.cover,
                          fallbackLabel: l10n.t('fallbackLabelDesign'),
                        )
                      : ColoredBox(
                          color: TuneAITheme.surfaceMuted,
                          child: Center(
                            child: Icon(
                              item.isFailed ? Icons.error_outline : Icons.hourglass_top_rounded,
                              color: TuneAITheme.textTertiary,
                            ),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.style.isNotEmpty ? l10n.maybeTranslate(item.style) : l10n.t('custom'),
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      l10n.maybeTranslate(item.status),
                      style: GoogleFonts.outfit(fontSize: 11, color: TuneAITheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailsTab extends StatelessWidget {
  final CarProject project;

  const _DetailsTab({required this.project});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SoftCard(
          child: Column(
            children: [
              _detailRow(l10n.t('make'), project.make),
              _detailRow(l10n.t('model'), project.model),
              _detailRow(l10n.t('year'), project.year?.toString() ?? l10n.t('notAvailable')),
              _detailRow(
                l10n.t('detailPhoto'),
                project.hasOriginalImage ? l10n.t('photoUploaded') : l10n.t('photoNotUploaded'),
              ),
              _detailRow(
                l10n.t('detailArchived'),
                project.isArchived ? l10n.t('yes') : l10n.t('no'),
              ),
            ],
          ),
        ),
        if (project.notes != null && project.notes!.isNotEmpty) ...[
          const SizedBox(height: 16),
          SectionTitle(title: l10n.t('buildNotesSection')),
          const SizedBox(height: 8),
          SoftCard(
            child: Text(
              project.notes!,
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, height: 1.45),
            ),
          ),
        ],
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
