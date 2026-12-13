import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/ui_kit.dart';

class LegalTermsScreen extends StatelessWidget {
  const LegalTermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('legal'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.t('lastUpdatedOctober2026'),
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 16),
          _legalExpansion(
            title: l10n.t('privacyPolicy'),
            icon: Icons.shield_outlined,
            body: l10n.t('privacyPolicyBody'),
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: l10n.t('termsOfService'),
            icon: Icons.description_outlined,
            body: l10n.t('termsOfServiceBody'),
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: l10n.t('contentGuidelines'),
            icon: Icons.gavel_rounded,
            body: l10n.t('contentGuidelinesBody'),
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: l10n.t('openSourceLicenses'),
            icon: Icons.code_rounded,
            body: l10n.t('openSourceLicensesBody'),
          ),
        ],
      ),
    );
  }

  Widget _legalExpansion({
    required String title,
    required IconData icon,
    required String body,
  }) {
    return SoftCard(
      padding: EdgeInsets.zero,
      child: Builder(
        builder: (context) => Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: TuneAITheme.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: TuneAITheme.primary, size: 22),
          ),
          title: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
          children: [
            Text(
              body,
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, height: 1.45, fontSize: 13),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
