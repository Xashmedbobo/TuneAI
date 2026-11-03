import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/credits_provider.dart';
import '../widgets/ui_kit.dart';
import 'purchase_credits_screen.dart';

class CreditHistoryScreen extends StatefulWidget {
  const CreditHistoryScreen({super.key});

  @override
  State<CreditHistoryScreen> createState() => _CreditHistoryScreenState();
}

class _CreditHistoryScreenState extends State<CreditHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CreditsProvider>().fetchTransactions();
    });
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final credits = context.watch<CreditsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('creditsAndHistory'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CreditPill(
              credits: credits.balance,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: TuneAITheme.primary,
        onRefresh: () => credits.fetchTransactions(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SoftCard(
              color: TuneAITheme.primarySoft,
              border: Border.all(color: TuneAITheme.primary.withValues(alpha: 0.2)),
              child: Column(
                children: [
                  Text(
                    l10n.t('availableBalance'),
                    style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt_rounded, color: TuneAITheme.primary, size: 36),
                      const SizedBox(width: 6),
                      Text(
                        '${credits.balance}',
                        style: GoogleFonts.outfit(
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          color: TuneAITheme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.t('credits'),
                        style: GoogleFonts.outfit(
                          color: TuneAITheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: l10n.t('buyCredits'),
                    icon: Icons.add_rounded,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SectionTitle(title: l10n.t('transactions')),
            const SizedBox(height: 12),
            if (credits.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (credits.transactions.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_rounded,
                title: l10n.t('noTransactionsYet'),
                subtitle: l10n.t('noTransactionsSubtitle'),
              )
            else
              ...credits.transactions.map((txn) {
                final isPositive = txn.amount > 0;
                final amountColor = isPositive ? TuneAITheme.success : TuneAITheme.danger;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: amountColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isPositive ? Icons.add_rounded : Icons.remove_rounded,
                            color: amountColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.maybeTranslate(txn.description),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.t('transactionMeta', {
                                  'transactionType': l10n.maybeTranslate(txn.transactionType),
                                  'dateTime': _formatDate(txn.createdAtUtc.toLocal()),
                                }),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${isPositive ? '+' : ''}${txn.amount}',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: amountColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
