import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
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
  String _paymentProvider = 'Simulated';
  bool _isProcessing = false;
  /// Stable for the in-flight attempt so double-taps / retries do not double-charge.
  String? _inFlightIdempotencyKey;
  String? _inFlightPackageId;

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

    final l10n = context.l10n;
    if (_paymentProvider != 'Simulated') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('storeBillingNotLive')),
          backgroundColor: TuneAITheme.warning,
        ),
      );
      setState(() => _paymentProvider = 'Simulated');
      return;
    }

    if (_inFlightIdempotencyKey == null || _inFlightPackageId != _selectedPackage!.id) {
      _inFlightPackageId = _selectedPackage!.id;
      _inFlightIdempotencyKey =
          'IDEM-${_selectedPackage!.id}-${DateTime.now().microsecondsSinceEpoch}';
    }

    setState(() => _isProcessing = true);

    final credits = context.read<CreditsProvider>();
    final success = await credits.purchasePackage(
      _selectedPackage!,
      paymentProvider: _paymentProvider,
      idempotencyKey: _inFlightIdempotencyKey,
    );

    if (mounted) {
      setState(() => _isProcessing = false);

      if (success) {
        _inFlightIdempotencyKey = null;
        _inFlightPackageId = null;
        context.read<AuthProvider>().updateCreditsLocally(credits.balance);

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: TuneAITheme.success),
                const SizedBox(width: 8),
                Text(l10n.t('purchaseComplete'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
              ],
            ),
            content: Text(
              l10n.t('purchaseSuccessBody', {
                'credits': '${_selectedPackage!.credits}',
                'balance': '${credits.balance}',
              }),
              style: GoogleFonts.outfit(height: 1.4),
            ),
            actions: [
              PrimaryButton(
                label: l10n.t('continueTuning'),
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
            content: Text(credits.errorMessage ?? l10n.t('paymentFailed')),
            backgroundColor: TuneAITheme.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final credits = context.watch<CreditsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('buyCredits'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GradientHeroBanner(
              title: l10n.t('fuelYourGarage'),
              subtitle: l10n.t('oneCreditOneRender'),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.t('simulatedPurchaseDevNote'),
              style: GoogleFonts.outfit(color: TuneAITheme.warning, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 20),
            if (credits.packages.isEmpty)
              EmptyState(
                icon: Icons.wifi_off_rounded,
                title: l10n.t('packagesUnavailable'),
                subtitle: l10n.t('packagesUnavailableSubtitle'),
              )
            else
              ...credits.packages.map((pkg) => _packageCard(l10n, pkg)),
            const SizedBox(height: 20),
            SectionTitle(title: l10n.t('paymentMethod')),
            const SizedBox(height: 10),
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      _paymentProvider == 'Simulated'
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: TuneAITheme.primary,
                    ),
                    title: Text(
                      l10n.t('sandboxSimulated'),
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      l10n.t('sandboxInstantTestCredits'),
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 11),
                    ),
                    onTap: () => setState(() => _paymentProvider = 'Simulated'),
                  ),
                  Divider(height: 1, color: TuneAITheme.border.withValues(alpha: 0.6)),
                  ListTile(
                    leading: Icon(
                      _paymentProvider == 'AppleInAppPurchase'
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: TuneAITheme.textTertiary,
                    ),
                    title: Text(
                      l10n.t('appStoreGooglePlay'),
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      l10n.t('storeBillingComingSoon'),
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 11),
                    ),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.t('storeBillingNotLive'))),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _selectedPackage == null
                  ? l10n.t('selectPackage')
                  : l10n.t('purchasePackagePrice', {
                      'credits': '${_selectedPackage!.credits}',
                      'price': _selectedPackage!.price.toStringAsFixed(2),
                    }),
              icon: Icons.lock_rounded,
              loading: _isProcessing,
              onPressed: _selectedPackage == null || _isProcessing ? null : _handlePurchase,
            ),
          ],
        ),
      ),
    );
  }

  Widget _packageCard(AppLocalizations l10n, CreditPackage pkg) {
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
                      Flexible(
                        child: Text(
                          l10n.t('creditsCount', {'count': '${pkg.credits}'}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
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
                            l10n.t('mostPopular'),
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
                    Text(
                      l10n.maybeTranslate(pkg.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
                    ),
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
