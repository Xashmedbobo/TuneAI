import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/auth_storage.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.camera_alt_outlined,
      'title': 'Capture Your Vehicle',
      'description': 'Take a photo or upload high-resolution images of your car. Our system preserves proportions and identity.',
      'color': TuneAITheme.accentCyan,
    },
    {
      'icon': Icons.auto_awesome,
      'title': 'AI Concept Styling',
      'description': 'Choose from Widebody, Cyberpunk, JDM, Stance, or Vintage Restomod. Fine-tune aerodynamic body kits and forged wheels.',
      'color': TuneAITheme.accentAmber,
    },
    {
      'icon': Icons.garage_outlined,
      'title': 'Build Your Dream Garage',
      'description': 'Save renders directly to your garage, compare before-and-after results, and share 4K concepts with car enthusiasts.',
      'color': TuneAITheme.accentCyan,
    },
  ];

  Future<void> _completeOnboarding() async {
    await AuthStorage.setOnboardingCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: _completeOnboarding,
                  child: const Text('SKIP', style: TextStyle(color: TuneAITheme.textSecondary, fontWeight: FontWeight.bold)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _currentIndex = i),
                  itemBuilder: (ctx, idx) {
                    final p = _pages[idx];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: TuneAITheme.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(color: p['color'] as Color, width: 2),
                          ),
                          child: Icon(p['icon'] as IconData, size: 70, color: p['color'] as Color),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          p['title'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          p['description'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, color: TuneAITheme.textSecondary, height: 1.5),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentIndex == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentIndex == i ? TuneAITheme.accentCyan : TuneAITheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    if (_currentIndex < _pages.length - 1) {
                      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                    } else {
                      _completeOnboarding();
                    }
                  },
                  child: Text(_currentIndex < _pages.length - 1 ? 'NEXT' : 'GET STARTED'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
