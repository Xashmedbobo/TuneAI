import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_storage.dart';
import 'auth_screen.dart';

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String subtitle;

  _OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  List<_OnboardingPage> _pages(AppLocalizations l10n) => [
        _OnboardingPage(
          icon: Icons.style_outlined,
          title: l10n.t('onboardingTitle1'),
          subtitle: l10n.t('onboardingSubtitle1'),
        ),
        _OnboardingPage(
          icon: Icons.auto_awesome_outlined,
          title: l10n.t('onboardingTitle2'),
          subtitle: l10n.t('onboardingSubtitle2'),
        ),
        _OnboardingPage(
          icon: Icons.garage_outlined,
          title: l10n.t('onboardingTitle3'),
          subtitle: l10n.t('onboardingSubtitle3'),
        ),
      ];

  Future<void> _completeOnboarding() async {
    await AuthStorage.setOnboardingCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  void _onNext(List<_OnboardingPage> pages) {
    if (_currentIndex < pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = _pages(l10n);

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _completeOnboarding,
                      child: Text(
                        l10n.t('skip'),
                        style: GoogleFonts.outfit(
                          color: TuneAITheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: pages.length,
                      onPageChanged: (i) => setState(() => _currentIndex = i),
                      itemBuilder: (context, index) {
                        final page = pages[index];
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            final short = constraints.maxHeight < 420;
                            final circle = short ? 140.0 : 200.0;
                            return SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: circle,
                                      height: circle,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            TuneAITheme.primary,
                                            TuneAITheme.primary.withValues(alpha: 0.75),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        boxShadow: TuneAITheme.softShadow,
                                      ),
                                      child: Container(
                                        margin: EdgeInsets.all(short ? 20 : 28),
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          page.icon,
                                          size: short ? 48 : 64,
                                          color: TuneAITheme.primary,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: short ? 24 : 40),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      child: Text(
                                        page.title,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          fontSize: short ? 22 : 26,
                                          fontWeight: FontWeight.w800,
                                          color: TuneAITheme.textPrimary,
                                          height: 1.25,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(
                                        page.subtitle,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          fontSize: 14,
                                          color: TuneAITheme.textSecondary,
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentIndex == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentIndex == i
                              ? TuneAITheme.primary
                              : TuneAITheme.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 88),
                ],
              ),
            ),
            Positioned(
              right: 24,
              bottom: 32,
              child: Material(
                color: TuneAITheme.primary,
                elevation: 0,
                shadowColor: TuneAITheme.primary.withValues(alpha: 0.4),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => _onNext(pages),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: TuneAITheme.softShadow,
                    ),
                    child: Icon(
                      _currentIndex < pages.length - 1
                          ? Icons.arrow_forward_rounded
                          : Icons.check_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
