import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/tuning_provider.dart';
import '../widgets/ui_kit.dart';

class TuningOptionsScreen extends StatelessWidget {
  const TuningOptionsScreen({super.key});

  IconData _partIcon(String part) {
    if (part.contains('Wheel') || part.contains('Tire') || part.contains('Calipers')) {
      return Icons.album_outlined;
    }
    if (part.contains('Wing') || part.contains('Spoiler')) {
      return Icons.flight_takeoff_rounded;
    }
    return Icons.directions_car_filled_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tuning = context.watch<TuningProvider>();

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(l10n.t('tuningOptions'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  l10n.t('tuningOptionsIntro'),
                  style: GoogleFonts.outfit(
                    color: TuneAITheme.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                ...TuneAIConstants.tuningPartsByCategory.entries.map((category) {
                  final title = category.key;
                  final parts = category.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(title: l10n.maybeTranslate(title)),
                        const SizedBox(height: 10),
                        SoftCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < parts.length; i++) ...[
                                if (i > 0) const Divider(height: 1, indent: 56),
                                SwitchListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                                  secondary: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: TuneAITheme.primarySoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _partIcon(parts[i]),
                                      color: TuneAITheme.primary,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    l10n.maybeTranslate(parts[i]),
                                    style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
                                  ),
                                  value: tuning.selectedParts.contains(parts[i]),
                                  activeThumbColor: Colors.white,
                                  onChanged: (_) => tuning.togglePart(parts[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: TuneAITheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: PrimaryButton(
                label: l10n.t('confirmSelected', {'count': '${tuning.selectedParts.length}'}),
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
