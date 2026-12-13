import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../widgets/authenticated_image.dart';
import '../l10n/app_localizations.dart';
import '../widgets/ui_kit.dart';
import 'generation_progress_screen.dart';
import 'image_picker_screen.dart';
import 'prompt_input_screen.dart';
import 'purchase_credits_screen.dart';
import 'style_selection_screen.dart';
import 'tuning_options_screen.dart';

class TuningStudioScreen extends StatelessWidget {
  final CarProject project;

  const TuningStudioScreen({super.key, required this.project});

  void _openImagePicker(BuildContext context, CarProject current) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ImagePickerScreen(project: current)),
    );
  }

  Future<void> _onGeneratePressed(
    BuildContext context, {
    required CarProject current,
    required bool hasCredits,
  }) async {
    final l10n = context.l10n;
    if (!hasCredits) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
      );
      return;
    }

    if (!current.hasOriginalImage) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.t('addYourCarPhoto'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
          content: Text(l10n.t('photoRequiredBeforeGenerate')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.t('continue'))),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx, false);
                _openImagePicker(context, current);
              },
              child: Text(l10n.t('choosePhoto')),
            ),
          ],
        ),
      );
      if (proceed != true || !context.mounted) return;
    }

    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GenerationProgressScreen(project: current)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tuning = context.watch<TuningProvider>();
    final auth = context.watch<AuthProvider>();
    final creditsProvider = context.watch<CreditsProvider>();
    final garage = context.watch<GarageProvider>();
    final apiService = context.read<ApiService>();
    final current = garage.projectById(project.id, fallback: project);
    final credits = auth.currentUser?.availableCredits ?? creditsProvider.balance;
    final hasCredits = credits >= 1;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(
          l10n.t('tuningStudio'),
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CreditPill(
              credits: credits,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                );
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SoftCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          child: Stack(
                            children: [
                              SizedBox(
                                height: 200,
                                width: double.infinity,
                                child: current.hasOriginalImage
                                    ? AuthenticatedImage(
                                        imageUrl: apiService.getProjectImageThumbUrl(current.id),
                                        fit: BoxFit.cover,
                                        fallbackLabel: l10n.t('fallbackVehiclePreview'),
                                      )
                                    : _PhotoPlaceholder(onChoose: () => _openImagePicker(context, current)),
                              ),
                              if (current.hasOriginalImage)
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.check_circle_rounded, color: TuneAITheme.success, size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.t('photoReady'),
                                          style: GoogleFonts.outfit(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: TuneAITheme.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: TuneAITheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                current.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: TuneAITheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              PrimaryButton(
                                label: current.hasOriginalImage ? l10n.t('changePhoto') : l10n.t('choosePhoto'),
                                icon: Icons.add_photo_alternate_outlined,
                                onPressed: () => _openImagePicker(context, current),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(
                    title: l10n.t('styleSection'),
                    actionLabel: l10n.t('seeAll'),
                    onAction: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const StyleSelectionScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SoftCard(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const StyleSelectionScreen()),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [TuneAITheme.primary, Color(0xFF3B82F6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _styleIcon(
                              tuning.selectedStyle?.id ?? tuning.selectedStyle?.name ?? '',
                            ),
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tuning.selectedStyle != null
                                    ? l10n.maybeTranslate(tuning.selectedStyle!.name)
                                    : l10n.t('selectAStyle'),
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tuning.selectedStyle?.description != null
                                    ? l10n.maybeTranslate(tuning.selectedStyle!.description)
                                    : l10n.t('pickAestheticForBuild'),
                                style: GoogleFonts.outfit(
                                  color: TuneAITheme.textSecondary,
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: TuneAITheme.textTertiary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(
                    title: l10n.t('optionsSection'),
                    actionLabel: l10n.t('configure'),
                    onAction: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TuningOptionsScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SoftCard(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TuningOptionsScreen()),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('partsSelectedCount', {'count': '${tuning.selectedParts.length}'}),
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: TuneAITheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (tuning.selectedParts.isEmpty)
                          Text(
                            l10n.t('tapToChooseParts'),
                            style: GoogleFonts.outfit(
                              color: TuneAITheme.textTertiary,
                              fontSize: 13,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: tuning.selectedParts.take(6).map((part) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: TuneAITheme.primarySoft,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  l10n.maybeTranslate(part),
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: TuneAITheme.primary,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(
                    title: l10n.t('promptSection'),
                    actionLabel: l10n.edit,
                    onAction: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PromptInputScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SoftCard(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PromptInputScreen()),
                      );
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.edit_note_rounded, color: TuneAITheme.primary, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            tuning.customPrompt.isNotEmpty
                                ? tuning.customPrompt
                                : l10n.t('promptPlaceholder'),
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              height: 1.45,
                              color: tuning.customPrompt.isNotEmpty
                                  ? TuneAITheme.textPrimary
                                  : TuneAITheme.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: TuneAITheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: PrimaryButton(
                label: hasCredits ? l10n.t('generateOneCredit') : l10n.t('getCreditsToGenerate'),
                icon: hasCredits ? Icons.auto_awesome_rounded : Icons.bolt_rounded,
                onPressed: () => _onGeneratePressed(
                  context,
                  current: current,
                  hasCredits: hasCredits,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _styleIcon(String idOrName) {
    switch (idOrName.toLowerCase()) {
      case 'sport':
        return Icons.speed_rounded;
      case 'jdm':
      case 'jdm midnight':
        return Icons.local_fire_department_rounded;
      case 'racing':
      case 'time-attack racing':
        return Icons.sports_motorsports_rounded;
      case 'luxury':
      case 'luxury vip':
        return Icons.diamond_outlined;
      case 'offroad':
      case 'off-road overland':
        return Icons.terrain_rounded;
      case 'restomod':
      case 'vintage restomod':
      case 'classic':
        return Icons.history_edu_rounded;
      case 'black_edition':
      case 'black edition':
        return Icons.contrast_rounded;
      case 'stance':
      case 'stance & camber':
        return Icons.airline_seat_flat_angled_rounded;
      case 'cyberpunk':
      case 'cyberpunk neon':
        return Icons.bolt_rounded;
      case 'custom':
      case 'custom vision':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.style_rounded;
    }
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  final VoidCallback onChoose;

  const _PhotoPlaceholder({required this.onChoose});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: TuneAITheme.primarySoft,
      child: InkWell(
        onTap: onChoose,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.directions_car_filled_rounded, color: TuneAITheme.primary, size: 40),
              const SizedBox(height: 8),
              Text(
                l10n.t('addYourCarPhoto'),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.t('addCarPhotoSubtitle'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.3),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.t('choosePhoto'),
                style: GoogleFonts.outfit(
                  color: TuneAITheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
