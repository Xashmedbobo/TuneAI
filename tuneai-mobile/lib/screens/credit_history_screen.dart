import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/credits_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final credits = context.watch<CreditsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Credits & Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: TuneAITheme.accentAmber),
            tooltip: 'Buy Credits',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: TuneAITheme.accentCyan,
        onRefresh: () => credits.fetchTransactions(),
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            // Balance Hero Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF262015), Color(0xFF14171F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TuneAITheme.accentAmber.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  const Text('Available Credit Balance', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bolt, color: TuneAITheme.accentAmber, size: 36),
                      const SizedBox(width: 6),
                      Text(
                        '${credits.balance}',
                        style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      const Text('Credits', style: TextStyle(color: TuneAITheme.accentAmber, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TuneAITheme.accentAmber,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('PURCHASE MORE CREDITS'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            const Text(
              'Audit Transaction Ledger',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            if (credits.isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: TuneAITheme.accentAmber)))
            else if (credits.transactions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Text('No credit transactions recorded.', style: TextStyle(color: TuneAITheme.textSecondary)),
                ),
              )
            else
              ...credits.transactions.map((txn) {
                final isPositive = txn.amount > 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isPositive ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPositive ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isPositive ? Colors.green : Colors.redAccent,
                        size: 20,
                      ),
                    ),
                    title: Text(txn.description, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text(
                      '${txn.transactionType} • ${_formatDate(txn.createdAtUtc)}',
                      style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 11),
                    ),
                    trailing: Text(
                      '${isPositive ? '+' : ''}${txn.amount} CR',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isPositive ? Colors.green : Colors.redAccent,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
