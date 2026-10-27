import 'package:flutter/material.dart';
import '../core/theme.dart';

class LegalTermsScreen extends StatelessWidget {
  const LegalTermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy & Terms'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TuneAI Terms of Service', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 6),
            const Text('Last updated: October 2026', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 16),
            _buildSection(
              '1. Image Ownership & Rights',
              'Users retain ownership of the vehicle images they upload. By using TuneAI, you grant the system a non-exclusive license to process your photo through the OpenAI Image API and store the resulting concepts in your private garage database.',
            ),
            _buildSection(
              '2. Credit Purchases & Refunds',
              'Tuning credits are digital goods used to request AI image generations. When a generation fails due to network or server errors, the expended credit is automatically returned to your available balance via our transactional refund policy.',
            ),
            _buildSection(
              '3. Data Storage & Privacy',
              'All original car photos, account details, and generated renderings are stored in a secure Microsoft SQL Server database with encrypted passwords (BCrypt) and JWT token authentication. We never sell your vehicle data to third parties.',
            ),
            _buildSection(
              '4. Content Moderation & Safety',
              'Submissions must adhere to OpenAI content safety policies. Prompts or images containing harmful, illegal, or harassing material will be rejected by automated moderation.',
            ),
            _buildSection(
              '5. Account Deletion',
              'Users can delete their account at any time through the Profile settings. Deletion permanently erases your garage projects, photos, and credit records.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: TuneAITheme.accentCyan)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: TuneAITheme.textSecondary, height: 1.45, fontSize: 13)),
        ],
      ),
    );
  }
}
