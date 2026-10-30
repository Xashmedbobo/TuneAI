import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/tuning_style.dart';
import '../providers/tuning_provider.dart';
import '../widgets/ui_kit.dart';

class StyleSelectionScreen extends StatelessWidget {
  const StyleSelectionScreen({super.key});

  String? _tagForStyle(TuningStyle style) {
    for (final entry in TuneAIConstants.styleCatalog) {
      if (entry['name']?.toLowerCase() == style.name.toLowerCase()) {
        return entry['tag'];
      }
    }
    return style.category.isNotEmpty ? style.category : null;
  }

  List<Color> _gradientForStyle(String name) {
    switch (name.toLowerCase()) {
      case 'sport':
        return const [Color(0xFF0066FF), Color(0xFF2563EB)];
      case 'jdm':
        return const [Color(0xFFDC2626), Color(0xFFEA580C)];
      case 'racing':
        return const [Color(0xFF111827), Color(0xFF374151)];
      case 'luxury':
        return const [Color(0xFF6366F1), Color(0xFF8B5CF6)];
      case 'offroad':
        return const [Color(0xFF059669), Color(0xFF10B981)];
      case 'classic':
        return const [Color(0xFF92400E), Color(0xFFD97706)];
      default:
        return const [TuneAITheme.primary, Color(0xFF3B82F6)];
    }
  }

  IconData _styleIcon(String name) {
    switch (name.toLowerCase()) {
      case 'sport':
        return Icons.speed_rounded;
      case 'jdm':
        return Icons.local_fire_department_rounded;
      case 'racing':
        return Icons.sports_motorsports_rounded;
      case 'luxury':
        return Icons.diamond_outlined;
      case 'offroad':
        return Icons.terrain_rounded;
      case 'classic':
        return Icons.history_edu_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tuning = context.watch<TuningProvider>();

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(l10n.t('chooseStyle'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: tuning.styles.isEmpty
          ? EmptyState(
              icon: Icons.style_outlined,
              title: l10n.t('loadingStyles'),
              subtitle: l10n.t('fetchingTuningAesthetics'),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.82,
              ),
              itemCount: tuning.styles.length,
              itemBuilder: (context, index) {
                final style = tuning.styles[index];
                final isSelected = tuning.selectedStyle?.id == style.id;
                final rawTag = _tagForStyle(style);
                final tag = rawTag != null ? l10n.maybeTranslate(rawTag) : l10n.t('custom');

                return SoftCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    tuning.setStyle(style);
                    Navigator.of(context).pop();
                  },
                  border: Border.all(
                    color: isSelected ? TuneAITheme.primary : TuneAITheme.border,
                    width: isSelected ? 2 : 1,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _gradientForStyle(style.name),
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: isSelected ? TuneAITheme.softShadow : null,
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Icon(_styleIcon(style.name), color: Colors.white, size: 40),
                              ),
                              if (isSelected)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.check_rounded, color: TuneAITheme.primary, size: 18),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.maybeTranslate(style.name),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: TuneAITheme.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: TuneAITheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
