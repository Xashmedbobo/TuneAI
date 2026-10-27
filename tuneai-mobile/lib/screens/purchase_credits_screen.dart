import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/credit_package.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';

class PurchaseCreditsScreen extends StatefulWidget {
  const PurchaseCreditsScreen({super.key});

  @override
  State<PurchaseCreditsScreen> createState() => _PurchaseCreditsScreenState();
}

class _PurchaseCreditsScreenState extends State<PurchaseCreditsScreen> {
  CreditPackage? _selectedPackage;
  String _paymentProvider = 'AppleInAppPurchase'; // AppleInAppPurchase, GooglePlayBilling, Stripe, Simulated
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final credits = context.read<CreditsProvider>();
      if (credits.packages.isNotEmpty) {
        setState(() => _selectedPackage = credits.packages.firstWhere((p) => p.isPopular, orElse: () => credits.packages.first));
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
        // Update user credits in auth provider
        context.read<AuthProvider>().updateCreditsLocally(credits.balance);

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: TuneAITheme.surfaceElevated,
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Purchase Complete!'),
              ],
            ),
            content: Text(
              'Successfully added ${_selectedPackage!.credits} credits to your account. Your new balance is ${credits.balance} credits.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('READY TO TUNE'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(credits.errorMessage ?? 'Payment failed.'),
            backgroundColor: Colors.red,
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
        title: const Text('Purchase Credits'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Credit Package',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              '1 Credit = 1 Full High-Resolution AI Image-to-Image Concept Tuning Render',
              style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),

            ...credits.packages.map((pkg) {
              final isSelected = _selectedPackage?.id == pkg.id;
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isSelected ? TuneAITheme.accentAmber : const Color(0xFF2C3240),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _selectedPackage = pkg),
                  child: Padding(
                    padding: const EdgeInsets.all(18.0),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isSelected ? TuneAITheme.accentAmber.withValues(alpha: 0.2) : TuneAITheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.bolt, color: isSelected ? TuneAITheme.accentAmber : TuneAITheme.textSecondary, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(pkg.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  if (pkg.isPopular) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: TuneAITheme.accentAmber,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text('POPULAR', style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${pkg.credits} Tuning Credits', style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                        Text(
                          '\$${pkg.price.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),

            const Text(
              'Store Billing & Payment System',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _paymentProvider == 'AppleInAppPurchase' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _paymentProvider == 'AppleInAppPurchase' ? TuneAITheme.accentCyan : TuneAITheme.textSecondary,
                    ),
                    title: const Text('Apple App Store Billing / Google Play In-App Purchase'),
                    subtitle: const Text('Native secure store account checkout', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 11)),
                    onTap: () => setState(() => _paymentProvider = 'AppleInAppPurchase'),
                  ),
                  const Divider(color: Color(0xFF2C3240)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _paymentProvider == 'Simulated' ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _paymentProvider == 'Simulated' ? TuneAITheme.accentCyan : TuneAITheme.textSecondary,
                    ),
                    title: const Text('Developer / Sandbox Mode (Simulated)'),
                    subtitle: const Text('Instant test credit grant for development', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 11)),
                    onTap: () => setState(() => _paymentProvider = 'Simulated'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: TuneAITheme.accentAmber,
                  foregroundColor: Colors.black,
                ),
                onPressed: _isProcessing ? null : _handlePurchase,
                icon: _isProcessing
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                    : const Icon(Icons.shopping_cart_checkout),
                label: Text(
                  _isProcessing
                      ? 'PROCESSING PAYMENT...'
                      : 'PURCHASE ${_selectedPackage?.credits ?? 0} CREDITS (\${_selectedPackage?.price.toStringAsFixed(2) ?? "0.00"})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
