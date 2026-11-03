import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/credits_provider.dart';
import '../providers/garage_provider.dart';
import '../providers/network_status_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/tuning_provider.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final network = context.watch<NetworkStatusProvider>();
    if (!network.isOffline) return const SizedBox.shrink();
    final l10n = context.l10n;

    return Material(
      color: const Color(0xFF7C2D12),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(
            children: [
              const Icon(Icons.cloud_off_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.t('offlineBanner'),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: network.isProbing
                    ? null
                    : () async {
                        final ok = await network.probe();
                        if (!context.mounted || !ok) return;
                        await Future.wait([
                          context.read<GarageProvider>().fetchProjects(),
                          context.read<CreditsProvider>().fetchBalance(),
                          context.read<NotificationsProvider>().fetchNotifications(),
                          context.read<TuningProvider>().fetchHistory(),
                        ]);
                      },
                child: network.isProbing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        l10n.retry,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps a scaffold body with a sticky offline strip when the API is unreachable.
class OfflineAwareBody extends StatelessWidget {
  final Widget child;

  const OfflineAwareBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const OfflineBanner(),
        Expanded(child: child),
      ],
    );
  }
}
