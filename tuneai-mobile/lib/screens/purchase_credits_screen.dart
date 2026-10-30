import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/credit_package.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../widgets/ui_kit.dart';

class PurchaseCreditsScreen extends StatefulWidget {
  const PurchaseCreditsScreen({super.key});

  @override
  State<PurchaseCreditsScreen> createState() => _PurchaseCreditsScreenState();
}

class _PurchaseCreditsScreenState extends State<PurchaseCreditsScreen> {
  CreditPackage? _selectedPackage;
  String _paymentProvider = 'AppleInAppPurchase';
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final credits = context.read<CreditsProvider>();
      if (credits.packages.isNotEmpty) {
        setState(
          () => _selectedPackage = credits.packages.firstWhere(
            (p) => p.isPopular,
            orElse: () => credits.packages.first,
          ),
        );
      }
    });
  }

  Future<void> _handlePurchase() async {
    if (_selectedPackage == null) return;

    setState(() => _isProcessing = true);

    final credits = context.read<CreditsProvider>();
    final success = await credits.purchasePackage(_selectedPackage!, paymentProvider: _paymentProvider);

    if (mounted) {
      setState(() => _isProcessing = false);

      if (success) {
        context.read<AuthProvider>().updateCreditsLocally(credits.balance);

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: TuneAITheme.success),
                const SizedBox(width: 8),
                Text('Purchase complete', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
              ],
            ),
            content: Text(
              'Successfully added ${_selectedPackage!.credits} credits. Your new balance is ${credits.balance} credits.',
              style: GoogleFonts.outfit(height: 1.4),
            ),
            actions: [
              PrimaryButton(
                label: 'Continue tuning',
                expanded: false,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(credits.errorMessage ?? 'Payment failed.'),
            backgroundColor: TuneAITheme.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final credits = context.watch<CreditsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Buy Credits', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GradientHeroBanner(
              title: 'Fuel your garage',
              subtitle: '1 credit = 1 full high-resolution AI tuning render',
            ),
            const SizedBox(height: 20),
            Text(
              'Simulated purchases work in Development/Test. Store billing verification is not live yet.',
              style: GoogleFonts.outfit(color: TuneAITheme.warning, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 20),
            if (credits.packages.isEmpty)
              const EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'Packages unavailable',
                subtitle: 'Check API connectivity in Settings and try again.',
              )
            else
              ...credits.packages.map((pkg) => _packageCard(pkg)),
            const SizedBox(height: 20),
            const SectionTitle(title: 'Payment method'),
            const SizedBox(height: 10),
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: 'AppleInAppPurchase',
                    groupValue: _paymentProvider,
                    activeColor: TuneAITheme.primary,
                    title: Text(
                      'App Store / Google Play',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Native secure store checkout',
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 11),
                    ),
                    onChanged: (v) => setState(() => _paymentProvider = v!),
                  ),
                  Divider(height: 1, color: TuneAITheme.border.withValues(alpha: 0.6)),
                  RadioListTile<String>(
                    value: 'Simulated',
                    groupValue: _paymentProvider,
                    activeColor: TuneAITheme.primary,
                    title: Text(
                      'Sandbox (Simulated)',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Instant test credit grant for development',
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 11),
                    ),
                    onChanged: (v) => setState(() => _paymentProvider = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _selectedPackage == null
                  ? 'Select a package'
                  : 'Purchase ${_selectedPackage!.credits} credits • \$${_selectedPackage!.price.toStringAsFixed(2)}',
              icon: Icons.lock_rounded,
              loading: _isProcessing,
              onPressed: _selectedPackage == null || _isProcessing ? null : _handlePurchase,
            ),
          ],
        ),
      ),
    );
  }

  Widget _packageCard(CreditPackage pkg) {
    final isSelected = _selectedPackage?.id == pkg.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        onTap: () => setState(() => _selectedPackage = pkg),
        border: Border.all(
          color: isSelected ? TuneAITheme.primary : TuneAITheme.border,
          width: isSelected ? 2 : 1,
        ),
        color: isSelected ? TuneAITheme.primarySoft.withValues(alpha: 0.35) : TuneAITheme.surface,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected ? TuneAITheme.primary.withValues(alpha: 0.15) : TuneAITheme.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.bolt_rounded,
                color: isSelected ? TuneAITheme.primary : TuneAITheme.textTertiary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${pkg.credits} credits',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      if (pkg.isPopular) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: TuneAITheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Most Popular',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (pkg.name.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(pkg.name, style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12)),
                  ],
                ],
              ),
            ),
            Text(
              '\$${pkg.price.toStringAsFixed(2)}',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 18, color: TuneAITheme.primary),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle_rounded, color: TuneAITheme.primary),
            ],
          ],
        ),
      ),
    );
  }
}
