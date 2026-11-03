import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/car_project.dart';
import '../services/api_service.dart';
import '../services/media_export_service.dart';
import '../widgets/authenticated_image.dart';
import '../widgets/ui_kit.dart';

class SaveShareScreen extends StatefulWidget {
  final CarProject project;
  final String imageId;

  const SaveShareScreen({
    super.key,
    required this.project,
    required this.imageId,
  });

  @override
  State<SaveShareScreen> createState() => _SaveShareScreenState();
}

class _SaveShareScreenState extends State<SaveShareScreen> {
  final MediaExportService _exportService = const MediaExportService();
  bool _isSaving = false;
  bool _isSharing = false;

  String get _fileName {
    final safeTitle = widget.project.title.replaceAll(RegExp(r'[^\w\-]+'), '_');
    return 'tuneai_${safeTitle}_${widget.imageId.substring(0, 8)}.png';
  }

  Future<Uint8List> _fetchAuthenticatedBytes(ApiService apiService) {
    final url = apiService.getGeneratedImageUrl(widget.imageId);
    return apiService.downloadImageBytes(url);
  }

  Future<void> _saveImage(ApiService apiService) async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSaving = true);
    final l10n = context.l10n;
    try {
      final bytes = await _fetchAuthenticatedBytes(apiService);
      final result = await _exportService.saveImageBytes(bytes, fileName: _fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.maybeTranslate(result.message)),
          backgroundColor: result.success ? TuneAITheme.success : TuneAITheme.danger,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t('downloadFailed', {'error': e.toString().replaceAll('Exception: ', '')}),
          ),
          backgroundColor: TuneAITheme.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareImage(ApiService apiService) async {
    if (_isSaving || _isSharing) return;
    setState(() => _isSharing = true);
    final l10n = context.l10n;
    try {
      final bytes = await _fetchAuthenticatedBytes(apiService);
      final result = await _exportService.shareImageBytes(
        bytes,
        fileName: _fileName,
        subject: l10n.t('shareSubject', {'title': widget.project.title}),
      );
      if (!mounted) return;
      if (result.message == 'Share cancelled.') {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.maybeTranslate(result.message)),
          backgroundColor: result.success ? TuneAITheme.success : TuneAITheme.danger,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.t('shareFailed', {'error': e.toString().replaceAll('Exception: ', '')}),
          ),
          backgroundColor: TuneAITheme.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _copyAuthenticatedEndpointHint(AppLocalizations l10n, String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.t('apiEndpointCopied'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final apiService = context.read<ApiService>();
    final imageUrl = apiService.getGeneratedImageUrl(widget.imageId);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('saveAndShareTitle'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SoftCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ColoredBox(
                    color: TuneAITheme.surfaceMuted,
                    child: AuthenticatedImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      fallbackLabel: l10n.t('fallbackConceptArt'),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.t('projectConceptArtTitle', {'title': widget.project.title}),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.t('authHeaderNote'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 24),
            SectionTitle(title: l10n.t('actionsSection')),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.download_rounded,
              title: l10n.t('saveToGallery'),
              subtitle: l10n.t('saveToGallerySubtitle'),
              isLoading: _isSaving,
              onTap: () => _saveImage(apiService),
            ),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.share_rounded,
              title: l10n.t('shareToSocialMedia'),
              subtitle: l10n.t('shareToSocialSubtitle'),
              isLoading: _isSharing,
              onTap: () => _shareImage(apiService),
            ),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.link_rounded,
              title: l10n.t('copyLink'),
              subtitle: l10n.t('copyLinkSubtitle'),
              onTap: () => _copyAuthenticatedEndpointHint(l10n, imageUrl),
            ),
            const SizedBox(height: 24),
            SectionTitle(title: l10n.t('shareToSection')),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Row(
                children: [
                  Expanded(child: _socialButton(l10n.t('instagram'), const Color(0xFFE4405F), Icons.camera_alt_outlined, () => _shareImage(apiService))),
                  Expanded(child: _socialButton(l10n.t('telegram'), const Color(0xFF0088CC), Icons.send_rounded, () => _shareImage(apiService))),
                  Expanded(child: _socialButton(l10n.t('whatsApp'), const Color(0xFF25D366), Icons.chat_rounded, () => _shareImage(apiService))),
                  Expanded(child: _socialButton(l10n.t('socialX'), TuneAITheme.textPrimary, Icons.tag_rounded, () => _shareImage(apiService))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.t('socialShareSheetHint'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: TuneAITheme.textTertiary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isLoading = false,
    required VoidCallback onTap,
  }) {
    return SoftCard(
      onTap: isLoading ? null : onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: TuneAITheme.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: isLoading
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  )
                : Icon(icon, color: TuneAITheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                Text(subtitle, style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.35)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: TuneAITheme.textTertiary),
        ],
      ),
    );
  }

  Widget _socialButton(String label, Color color, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: _isSharing ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w600, color: TuneAITheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
