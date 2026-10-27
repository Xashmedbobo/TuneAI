import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import 'generated_result_screen.dart';

class GenerationProgressScreen extends StatefulWidget {
  final CarProject project;

  const GenerationProgressScreen({super.key, required this.project});

  @override
  State<GenerationProgressScreen> createState() => _GenerationProgressScreenState();
}

class _GenerationProgressScreenState extends State<GenerationProgressScreen> {
  int _stepIndex = 0;
  final List<String> _steps = [
    'Validating vehicle photo and geometry...',
    'Injecting aerodynamic and styling parameters...',
    'Submitting to OpenAI Image API...',
    'Rendering high-resolution automotive textures...',
    'Persisting concept binary into SQL Server...',
  ];

  @override
  void initState() {
    super.initState();
    _startGeneration();
  }

  Future<void> _startGeneration() async {
    final tuning = context.read<TuningProvider>();

    // Simulated progress stepper while real API request runs
    _advanceSteps();

    final result = await tuning.startTuningGeneration(widget.project);

    // Synchronize authoritative user credits from server in auth & credits providers
    if (mounted) {
      final creditsProvider = context.read<CreditsProvider>();
      final auth = context.read<AuthProvider>();
      final apiService = context.read<ApiService>();
      try {
        final serverBalance = await apiService.getCreditBalance();
        auth.updateCreditsLocally(serverBalance);
        await creditsProvider.fetchBalance();
      } catch (_) {}
    }

    if (!mounted) return;

    if (result != null && result.isCompleted && result.generatedImageIds.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GeneratedResultScreen(
            project: widget.project,
            request: result,
            imageId: result.generatedImageIds.first,
          ),
        ),
      );
    }
  }

  void _advanceSteps() async {
    for (int i = 0; i < _steps.length - 1; i++) {
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;
      setState(() => _stepIndex = i + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();
    final isFailed = tuning.state == TuningState.failed;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isFailed) ...[
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: TuneAITheme.surfaceElevated,
                    border: Border.all(color: TuneAITheme.accentCyan, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: TuneAITheme.accentCyan.withValues(alpha: 0.3),
                        blurRadius: 25,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: CircularProgressIndicator(color: TuneAITheme.accentCyan, strokeWidth: 3),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                Text(
                  'Tuning ${widget.project.title}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  tuning.selectedStyle?.name ?? 'AI Custom Tuning',
                  style: const TextStyle(color: TuneAITheme.accentAmber, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),

                // Step status text
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: TuneAITheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _steps[_stepIndex],
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
                  ),
                ),
              ] else ...[
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red.withValues(alpha: 0.15),
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                  child: const Icon(Icons.error_outline, size: 50, color: Colors.red),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Generation Failed',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  tuning.errorMessage ?? 'An error occurred during AI processing.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TuneAITheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: TuneAITheme.accentAmber.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.replay, color: TuneAITheme.accentAmber, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '1 Credit has been automatically refunded to your account.',
                        style: TextStyle(color: TuneAITheme.accentAmber, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('BACK TO TUNING STUDIO'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
