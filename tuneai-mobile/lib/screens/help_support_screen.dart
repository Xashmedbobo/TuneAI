import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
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

  static const List<Map<String, String>> _faqs = [
    {
      'category': 'getting_started',
      'q': 'How does image-to-image AI tuning work?',
      'a':
          'TuneAI uploads your original car photo into the Microsoft SQL Server database. The ASP.NET Core backend sends the image and your chosen style/modifications to the OpenAI Image-to-Image editing API. The AI renders realistic aerodynamic parts, rims, and body modifications while strictly preserving your car\'s proportions, perspective, and background.',
    },
    {
      'category': 'best_results',
      'q': 'What photos produce the best AI results?',
      'a':
          'Take clear daylight photos of your car from a 3/4 front angle, direct side profile, or 3/4 rear angle. Avoid extreme dark shadows or heavy motion blur.',
    },
    {
      'category': 'credits',
      'q': 'What happens if a tuning generation fails?',
      'a':
          'TuneAI enforces an atomic credit refund policy. If OpenAI rejects a prompt or encounters a network timeout, your account is immediately refunded 1 credit and an audit record is logged.',
    },
    {
      'category': 'getting_started',
      'q': 'Where are my generated concepts stored?',
      'a':
          'All original images and generated tuning concepts are stored securely in the Microsoft SQL Server database as VARBINARY(MAX) payloads.',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, String>> get _filteredFaqs {
    if (_query.trim().isEmpty) return _faqs;
    final q = _query.toLowerCase();
    return _faqs
        .where((f) => f['q']!.toLowerCase().contains(q) || f['a']!.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _copySupportEmail() async {
    await Clipboard.setData(const ClipboardData(text: 'support@tuneai.app'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Support email copied: support@tuneai.app')),
    );
  }

  String _categoryLabel(String id) {
    switch (id) {
      case 'getting_started':
        return 'Getting Started';
      case 'best_results':
        return 'Best Results';
      case 'credits':
        return 'Credits & Payments';
      default:
        return id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final faqList = _filteredFaqs.where((f) {
      if (_expandedCategory == null) return true;
      return f['category'] == _expandedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Help & Support', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search help articles…',
              prefixIcon: Icon(Icons.search_rounded, color: TuneAITheme.primary),
            ),
          ),
          const SizedBox(height: 20),
          const GradientHeroBanner(
            title: 'We\'re here to help',
            subtitle: 'Guides, credits, and direct support for your garage projects.',
            trailing: Icon(Icons.support_agent_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 20),
          const SectionTitle(title: 'Browse topics'),
          const SizedBox(height: 12),
          _categoryCard(
            id: 'getting_started',
            icon: Icons.rocket_launch_rounded,
            title: 'Getting Started',
            subtitle: 'Upload photos and run your first tune',
          ),
          const SizedBox(height: 10),
          _categoryCard(
            id: 'best_results',
            icon: Icons.photo_camera_rounded,
            title: 'Best Results',
            subtitle: 'Angles, lighting, and photo tips',
          ),
          const SizedBox(height: 10),
          _categoryCard(
            id: 'credits',
            icon: Icons.bolt_rounded,
            title: 'Credits & Payments',
            subtitle: 'Purchases, refunds, and billing',
          ),
          const SizedBox(height: 10),
          SoftCard(
            onTap: _copySupportEmail,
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
                      Text('Contact Support', style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text(
                        'Tap to copy support@tuneai.app',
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
            title: _expandedCategory == null ? 'FAQ' : 'FAQ • ${_categoryLabel(_expandedCategory!)}',
            actionLabel: _expandedCategory == null ? null : 'Show all',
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
                'No articles match your search.',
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
