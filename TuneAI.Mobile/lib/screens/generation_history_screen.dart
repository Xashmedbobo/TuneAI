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
import 'generated_result_screen.dart';

class GenerationHistoryScreen extends StatefulWidget {
  const GenerationHistoryScreen({super.key});

  @override
  State<GenerationHistoryScreen> createState() => _GenerationHistoryScreenState();
}

class _GenerationHistoryScreenState extends State<GenerationHistoryScreen> {
  static const _monthKeys = [
    'monthJan',
    'monthFeb',
    'monthMar',
    'monthApr',
    'monthMay',
    'monthJun',
    'monthJul',
    'monthAug',
    'monthSep',
    'monthOct',
    'monthNov',
    'monthDec',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TuningProvider>().fetchHistory();
      context.read<GarageProvider>().fetchProjects();
    });
  }

  String _formatDate(AppLocalizations l10n, DateTime dt) {
    return l10n.t('dateFormatted', {
      'month': l10n.t(_monthKeys[dt.month - 1]),
      'day': '${dt.day}',
      'year': '${dt.year}',
    });
  }

  String _rowTitle(
    AppLocalizations l10n,
    CarProject project,
    GenerationRequest item,
    TuningProvider tuning,
  ) {
    final base = project.title.trim().isNotEmpty ? project.title : l10n.t('customCar');
    final styleLabel = tuning.styleDisplayName(item.style);
    final style = styleLabel.isNotEmpty ? l10n.maybeTranslate(styleLabel) : l10n.t('tuningFallback');
    return l10n.t('historyRowTitle', {'projectTitle': base, 'style': style});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tuning = context.watch<TuningProvider>();
    final garage = context.watch<GarageProvider>();
    final apiService = context.read<ApiService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('generationHistory'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
        color: TuneAITheme.primary,
        onRefresh: () => tuning.fetchHistory(),
        child: tuning.isLoadingHistory
            ? const Center(child: CircularProgressIndicator())
            : tuning.historyError != null && tuning.history.isEmpty
                ? EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: l10n.t('couldNotLoadHistory'),
                    subtitle: tuning.historyError!,
                    action: PrimaryButton(
                      label: l10n.t('retry'),
                      icon: Icons.refresh_rounded,
                      expanded: false,
                      onPressed: () => tuning.fetchHistory(),
                    ),
                  )
            : tuning.history.isEmpty
                ? EmptyState(
                    icon: Icons.history_rounded,
                    title: l10n.t('noGenerationsYet'),
                    subtitle: l10n.t('noGenerationsSubtitle'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: tuning.history.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = tuning.history[index];
                      final project = garage.projects.firstWhere(
                        (p) => p.id == item.carProjectId,
                        orElse: () => CarProject(
                          id: item.carProjectId,
                          userId: item.userId,
                          title: l10n.t('customCar'),
                          make: l10n.t('placeholderMakeVehicle'),
                          model: l10n.t('placeholderModelBuild'),
                          createdAtUtc: item.createdAtUtc,
                          updatedAtUtc: item.createdAtUtc,
                        ),
                      );
                      return _buildHistoryRow(l10n, item, project, apiService, tuning);
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryRow(
    AppLocalizations l10n,
    GenerationRequest item,
    CarProject project,
    ApiService apiService,
    TuningProvider tuning,
  ) {
    final hasImage = item.isCompleted && item.generatedImageIds.isNotEmpty;
    final imageId = hasImage ? item.generatedImageIds.first : null;

    return SoftCard(
      onTap: () {
        if (hasImage) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => GeneratedResultScreen(
                project: project,
                request: item,
                imageId: imageId!,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.t('statusSnack', {
                  'status': l10n.maybeTranslate(item.status),
                  'errorMessage': item.errorMessage ?? '',
                }),
              ),
            ),
          );
        }
      },
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 64,
              height: 64,
              color: TuneAITheme.surfaceMuted,
              child: hasImage
                  ? AuthenticatedImage(
                      imageUrl: apiService.getGeneratedImageThumbUrl(imageId!),
                      fit: BoxFit.cover,
                      width: 64,
                      height: 64,
                      fallbackIcon: Icons.auto_awesome_rounded,
                      fallbackLabel: l10n.t('fallbackConcept'),
                    )
                  : Icon(
                      item.isFailed ? Icons.error_outline_rounded : Icons.hourglass_top_rounded,
                      color: item.isFailed ? TuneAITheme.danger : TuneAITheme.warning,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _rowTitle(l10n, project, item, tuning),
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(l10n, item.createdAtUtc.toLocal()),
                  style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
                ),
                if (!item.isCompleted) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.maybeTranslate(item.status),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: item.isFailed ? TuneAITheme.danger : TuneAITheme.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: TuneAITheme.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, size: 14, color: TuneAITheme.primary),
                const SizedBox(width: 2),
                Text(
                  '${item.creditsCost}',
                  style: GoogleFonts.outfit(
                    color: TuneAITheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: TuneAITheme.textTertiary),
        ],
      ),
    );
  }
}
