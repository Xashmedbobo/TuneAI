import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../widgets/ui_kit.dart';

class LegalTermsScreen extends StatelessWidget {
  const LegalTermsScreen({super.key});

  static const String _privacyBody =
      'All original car photos, account details, and generated renderings are stored in a secure Microsoft SQL Server database with encrypted passwords (BCrypt) and JWT token authentication. We never sell your vehicle data to third parties. TuneAI processes images only to deliver tuning results to your private garage.';

  static const String _termsBody =
      'Users retain ownership of the vehicle images they upload. By using TuneAI, you grant the system a non-exclusive license to process your photo through the OpenAI Image API and store the resulting concepts in your private garage database.\n\n'
      'Tuning credits are digital goods used to request AI image generations. When a generation fails due to network or server errors, the expended credit is automatically returned to your available balance via our transactional refund policy.\n\n'
      'Users can delete their account at any time through Profile settings. Deletion permanently erases your garage projects, photos, and credit records.';

  static const String _contentBody =
      'Submissions must adhere to OpenAI content safety policies. Prompts or images containing harmful, illegal, or harassing material will be rejected by automated moderation. Do not upload content you do not have rights to use.';

  static const String _licensesBody =
      'TuneAI mobile is built with Flutter and uses open-source packages including provider, google_fonts, http, shared_preferences, and others. Each package is subject to its respective license (typically MIT or BSD). Full dependency notices ship with the production build artifacts.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Legal', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Last updated: October 2026',
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 16),
          _legalExpansion(
            title: 'Privacy Policy',
            icon: Icons.shield_outlined,
            body: _privacyBody,
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: 'Terms of Service',
            icon: Icons.description_outlined,
            body: _termsBody,
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: 'Content Guidelines',
            icon: Icons.gavel_rounded,
            body: _contentBody,
          ),
          const SizedBox(height: 10),
          _legalExpansion(
            title: 'Open Source Licenses',
            icon: Icons.code_rounded,
            body: _licensesBody,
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
