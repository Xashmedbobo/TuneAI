import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../widgets/authenticated_image.dart';
import '../widgets/ui_kit.dart';
import 'before_after_screen.dart';
import 'generation_progress_screen.dart';
import 'save_share_screen.dart';
import 'tuning_options_screen.dart';

class GeneratedResultScreen extends StatefulWidget {
  final CarProject project;
  final GenerationRequest request;
  final String imageId;

  const GeneratedResultScreen({
    super.key,
    required this.project,
    required this.request,
    required this.imageId,
  });

  @override
  State<GeneratedResultScreen> createState() => _GeneratedResultScreenState();
}

class _GeneratedResultScreenState extends State<GeneratedResultScreen> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.request.isImageFavorite(widget.imageId);
  }

  void _openSaveShare() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SaveShareScreen(project: widget.project, imageId: widget.imageId),
      ),
    );
  }

  String _translateTargetParts(AppLocalizations l10n, String parts) {
    return parts.split(',').map((part) => l10n.maybeTranslate(part.trim())).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final apiService = context.read<ApiService>();
    final tuning = context.read<TuningProvider>();
    final imageUrl = apiService.getGeneratedImageUrl(widget.imageId);

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(l10n.t('yourResult'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SoftCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ColoredBox(
                    color: TuneAITheme.surfaceMuted,
                    child: AuthenticatedImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      fallbackLabel: l10n.t('fallbackAiConceptRender'),
                      fallbackIcon: Icons.auto_awesome_rounded,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.maybeTranslate(
                            context.watch<TuningProvider>().styleDisplayName(widget.request.style),
                          ),
                          style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: TuneAITheme.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.request.resolution,
                          style: GoogleFonts.outfit(
                            color: TuneAITheme.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.t('resultSubtitle', {'displayName': widget.project.displayName}),
                    style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 14),
                  ),
                  if (widget.request.targetParts != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _translateTargetParts(l10n, widget.request.targetParts!),
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _IconAction(
                          icon: Icons.download_rounded,
                          label: l10n.download,
                          onTap: _openSaveShare,
                        ),
                        _IconAction(
                          icon: Icons.share_outlined,
                          label: l10n.share,
                          onTap: _openSaveShare,
                        ),
                        _IconAction(
                          icon: _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          label: l10n.t('favorite'),
                          color: _isFavorite ? TuneAITheme.danger : TuneAITheme.textPrimary,
                          onTap: () async {
                            final newFav = await tuning.toggleFavorite(widget.imageId);
                            if (mounted) setState(() => _isFavorite = newFav);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: l10n.t('generateAgain'),
                    icon: Icons.refresh_rounded,
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => GenerationProgressScreen(project: widget.project),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const TuningOptionsScreen()),
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.tune_rounded, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.t('editOptions'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.project.hasOriginalImage) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BeforeAfterScreen(
                                    project: widget.project,
                                    generatedImageId: widget.imageId,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.compare_arrows_rounded, size: 18),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.t('beforeAfter'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: l10n.t('saveAndShare'),
                    icon: Icons.ios_share_rounded,
                    onPressed: _openSaveShare,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _IconAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: color ?? TuneAITheme.primary, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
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
