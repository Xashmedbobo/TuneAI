import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/auth_storage.dart';
import '../widgets/ui_kit.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkNextDestination();
  }

  Future<void> _checkNextDestination() async {
    final authProvider = context.read<AuthProvider>();
    await Future.wait([
      authProvider.ensureInitialized(),
      Future.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;

    final onboardingDone = await AuthStorage.isOnboardingCompleted();
    if (!mounted) return;

    if (!onboardingDone) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    } else if (authProvider.isAuthenticated) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: TuneAITheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final short = constraints.maxHeight < 560;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const TuneLogoMark(size: 56),
                    const SizedBox(height: 16),
                    Text(
                      TuneAIConstants.appName,
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: TuneAITheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: short ? 24 : 48),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 280),
                      padding: EdgeInsets.symmetric(
                        vertical: short ? 20 : 36,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        color: TuneAITheme.primarySoft,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: TuneAITheme.border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.directions_car_filled_outlined,
                            size: short ? 56 : 88,
                            color: TuneAITheme.primary.withValues(alpha: 0.85),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: 120,
                            height: 4,
                            decoration: BoxDecoration(
                              color: TuneAITheme.primary.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: short ? 24 : 40),
                    Text(
                      l10n.appTagline,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: TuneAITheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: short ? 32 : 56),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: TuneAITheme.primary.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
