import 'package:flutter/material.dart';
import '../core/theme.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  final List<Map<String, String>> _faqs = const [
    {
      'q': 'How does image-to-image AI tuning work?',
      'a': 'TuneAI uploads your original car photo into the Microsoft SQL Server database. The ASP.NET Core backend sends the image and your chosen style/modifications to the OpenAI Image-to-Image editing API. The AI renders realistic aerodynamic parts, rims, and body modifications while strictly preserving your car\'s proportions, perspective, and background.'
    },
    {
      'q': 'What photos produce the best AI results?',
      'a': 'Take clear daylight photos of your car from a 3/4 front angle, direct side profile, or 3/4 rear angle. Avoid extreme dark shadows or heavy motion blur.'
    },
    {
      'q': 'What happens if a tuning generation fails?',
      'a': 'TuneAI enforces an atomic credit refund policy. If OpenAI rejects a prompt or encounters a network timeout, your account is immediately refunded 1 credit and an audit record is logged.'
    },
    {
      'q': 'Where are my generated concepts stored?',
      'a': 'All original images and generated tuning concepts are stored securely in the Microsoft SQL Server database as VARBINARY(MAX) payloads.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: TuneAITheme.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.support_agent, color: TuneAITheme.accentCyan, size: 28),
                    SizedBox(width: 10),
                    Text('Automotive Support Team', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Need assistance with your vehicle project or account credits? We are here to help.',
                  style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Support ticket created: support@tuneai.app'), backgroundColor: TuneAITheme.surfaceElevated),
                    );
                  },
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('CONTACT SUPPORT'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Frequently Asked Questions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._faqs.map(
            (faq) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                title: Text(faq['q']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(faq['a']!, style: const TextStyle(color: TuneAITheme.textSecondary, height: 1.4, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
