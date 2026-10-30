import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/ui_kit.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _expandedCategory;

  List<Map<String, String>> _faqs(AppLocalizations l10n) => [
        {
          'category': 'getting_started',
          'q': l10n.t('faqQ1'),
          'a': l10n.t('faqA1'),
        },
        {
          'category': 'best_results',
          'q': l10n.t('faqQ2'),
          'a': l10n.t('faqA2'),
        },
        {
          'category': 'credits',
          'q': l10n.t('faqQ3'),
          'a': l10n.t('faqA3'),
        },
        {
          'category': 'getting_started',
          'q': l10n.t('faqQ4'),
          'a': l10n.t('faqA4'),
        },
      ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, String>> _filteredFaqs(AppLocalizations l10n) {
    final faqs = _faqs(l10n);
    if (_query.trim().isEmpty) return faqs;
    final q = _query.toLowerCase();
    return faqs
        .where((f) => f['q']!.toLowerCase().contains(q) || f['a']!.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _copySupportEmail(AppLocalizations l10n) async {
    await Clipboard.setData(const ClipboardData(text: 'support@tuneai.app'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.t('supportEmailCopied'))),
    );
  }

  String _categoryLabel(AppLocalizations l10n, String id) {
    switch (id) {
      case 'getting_started':
        return l10n.t('gettingStarted');
      case 'best_results':
        return l10n.t('bestResults');
      case 'credits':
        return l10n.t('creditsAndPayments');
      default:
        return id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final faqList = _filteredFaqs(l10n).where((f) {
      if (_expandedCategory == null) return true;
      return f['category'] == _expandedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('helpAndSupport'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: l10n.t('searchHelpArticles'),
              prefixIcon: const Icon(Icons.search_rounded, color: TuneAITheme.primary),
            ),
          ),
          const SizedBox(height: 20),
          GradientHeroBanner(
            title: l10n.t('wereHereToHelp'),
            subtitle: l10n.t('helpHeroSubtitle'),
            trailing: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          SectionTitle(title: l10n.t('browseTopics')),
          const SizedBox(height: 12),
          _categoryCard(
            id: 'getting_started',
            icon: Icons.rocket_launch_rounded,
            title: l10n.t('gettingStarted'),
            subtitle: l10n.t('gettingStartedSubtitle'),
          ),
          const SizedBox(height: 10),
          _categoryCard(
            id: 'best_results',
            icon: Icons.photo_camera_rounded,
            title: l10n.t('bestResults'),
            subtitle: l10n.t('bestResultsSubtitle'),
          ),
          const SizedBox(height: 10),
          _categoryCard(
            id: 'credits',
            icon: Icons.bolt_rounded,
            title: l10n.t('creditsAndPayments'),
            subtitle: l10n.t('creditsAndPaymentsSubtitle'),
          ),
          const SizedBox(height: 10),
          SoftCard(
            onTap: () => _copySupportEmail(l10n),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: TuneAITheme.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.mail_outline_rounded, color: TuneAITheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('contactSupport'),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      Text(
                        l10n.t('tapToCopySupportEmail'),
                        style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.content_copy_rounded, color: TuneAITheme.textTertiary, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionTitle(
            title: _expandedCategory == null
                ? l10n.t('faq')
                : l10n.t('faqCategory', {'category': _categoryLabel(l10n, _expandedCategory!)}),
            actionLabel: _expandedCategory == null ? null : l10n.t('showAll'),
            onAction: _expandedCategory == null ? null : () => setState(() => _expandedCategory = null),
          ),
          const SizedBox(height: 12),
          ...faqList.map(
            (faq) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    title: Text(
                      faq['q']!,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    children: [
                      Text(
                        faq['a']!,
                        style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, height: 1.45, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (faqList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                l10n.t('noArticlesMatchSearch'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _categoryCard({
    required String id,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _expandedCategory == id;
    return SoftCard(
      onTap: () => setState(() => _expandedCategory = selected ? null : id),
      color: selected ? TuneAITheme.primarySoft.withValues(alpha: 0.5) : TuneAITheme.surface,
      border: Border.all(color: selected ? TuneAITheme.primary : TuneAITheme.border, width: selected ? 1.5 : 1),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: TuneAITheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: TuneAITheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(subtitle, style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Icon(
            selected ? Icons.expand_less_rounded : Icons.chevron_right_rounded,
            color: TuneAITheme.textTertiary,
          ),
        ],
      ),
    );
  }
}
