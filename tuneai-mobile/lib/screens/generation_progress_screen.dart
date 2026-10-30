import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/auth_provider.dart';
import '../providers/credits_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../widgets/ui_kit.dart';
import 'generated_result_screen.dart';

class GenerationProgressScreen extends StatefulWidget {
  final CarProject project;

  const GenerationProgressScreen({super.key, required this.project});

  @override
  State<GenerationProgressScreen> createState() => _GenerationProgressScreenState();
}

class _GenerationProgressScreenState extends State<GenerationProgressScreen> {
  int _stepIndex = 0;
  double _displayProgress = 0.08;

  final List<_ProgressStep> _steps = const [
    _ProgressStep('Analyzing photo', Icons.photo_camera_outlined),
    _ProgressStep('Applying style', Icons.palette_outlined),
    _ProgressStep('Rendering details', Icons.auto_awesome_outlined),
    _ProgressStep('Saving your concept', Icons.cloud_done_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _startGeneration();
  }

  Future<void> _startGeneration() async {
    final tuning = context.read<TuningProvider>();
    setState(() {
      _stepIndex = 0;
      _displayProgress = 0.08;
    });
    _advanceSteps();

    final result = await tuning.startTuningGeneration(widget.project);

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
      setState(() {
        _stepIndex = _steps.length - 1;
        _displayProgress = 1.0;
      });
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GeneratedResultScreen(
            project: widget.project,
            request: result,
            imageId: result.generatedImageIds.first,
          ),
        ),
      );
      return;
    }

    if (tuning.state != TuningState.failed) {
      tuning.markGenerationIncomplete(
        result == null
            ? 'Generation did not return a completed result.'
            : 'Generation finished without a usable image. Status: ${result.status}.',
      );
    }
  }

  void _advanceSteps() async {
    for (int i = 0; i < _steps.length - 1; i++) {
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      final tuning = context.read<TuningProvider>();
      if (tuning.state == TuningState.failed || tuning.state == TuningState.completed) return;
      setState(() {
        _stepIndex = i + 1;
        _displayProgress = ((i + 2) / (_steps.length + 1)).clamp(0.0, 0.92);
      });
    }
  }

  int get _percent => (_displayProgress * 100).round().clamp(0, 100);

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();
    final isFailed = tuning.state == TuningState.failed;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: isFailed,
        title: Text(
          isFailed ? 'Generation failed' : 'Generating',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: isFailed ? _buildFailure(tuning) : _buildProgress(tuning),
        ),
      ),
    );
  }

  Widget _buildProgress(TuningProvider tuning) {
    return Column(
      children: [
        const Spacer(),
        SizedBox(
          width: 160,
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 160,
                height: 160,
                child: CircularProgressIndicator(
                  value: _displayProgress,
                  strokeWidth: 8,
                  backgroundColor: TuneAITheme.primarySoft,
                  color: TuneAITheme.primary,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.directions_car_filled_rounded,
                    size: 36,
                    color: TuneAITheme.primary.withValues(alpha: 0.85),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_percent%',
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: TuneAITheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Tuning ${widget.project.title}',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          tuning.selectedStyle?.name ?? 'AI custom tuning',
          style: GoogleFonts.outfit(
            color: TuneAITheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 32),
        SoftCard(
          child: Column(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                _StepRow(
                  step: _steps[i],
                  state: i < _stepIndex
                      ? _StepState.done
                      : i == _stepIndex
                          ? _StepState.active
                          : _StepState.pending,
                ),
              ],
            ],
          ),
        ),
        const Spacer(flex: 2),
        Text(
          'This usually takes under a minute',
          style: GoogleFonts.outfit(color: TuneAITheme.textTertiary, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildFailure(TuningProvider tuning) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: TuneAITheme.danger.withValues(alpha: 0.1),
            border: Border.all(color: TuneAITheme.danger.withValues(alpha: 0.5)),
          ),
          child: const Icon(Icons.error_outline_rounded, size: 44, color: TuneAITheme.danger),
        ),
        const SizedBox(height: 24),
        Text(
          'Something went wrong',
          style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          tuning.errorMessage ?? 'An error occurred during AI processing.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 14, height: 1.45),
        ),
        if ((tuning.errorMessage ?? '').toLowerCase().contains('refund')) ...[
          const SizedBox(height: 16),
          SoftCard(
            color: TuneAITheme.warning.withValues(alpha: 0.08),
            child: Row(
              children: [
                const Icon(Icons.replay_rounded, color: TuneAITheme.warning, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Credits for this attempt were refunded.',
                    style: GoogleFonts.outfit(
                      color: TuneAITheme.warning,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Back to studio',
          onPressed: () {
            context.read<TuningProvider>().resetTuningStudio();
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () async {
            context.read<TuningProvider>().resetTuningStudio();
            await _startGeneration();
          },
          child: Text('Retry', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

enum _StepState { pending, active, done }

class _ProgressStep {
  final String label;
  final IconData icon;
  const _ProgressStep(this.label, this.icon);
}

class _StepRow extends StatelessWidget {
  final _ProgressStep step;
  final _StepState state;

  const _StepRow({required this.step, required this.state});

  @override
  Widget build(BuildContext context) {
    final Color iconColor;
    final Widget trailing;
    switch (state) {
      case _StepState.done:
        iconColor = TuneAITheme.success;
        trailing = const Icon(Icons.check_circle_rounded, color: TuneAITheme.success, size: 22);
      case _StepState.active:
        iconColor = TuneAITheme.primary;
        trailing = const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        );
      case _StepState.pending:
        iconColor = TuneAITheme.textTertiary;
        trailing = Icon(Icons.radio_button_unchecked, color: TuneAITheme.textTertiary.withValues(alpha: 0.6), size: 20);
    }

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(step.icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            step.label,
            style: GoogleFonts.outfit(
              fontWeight: state == _StepState.active ? FontWeight.w700 : FontWeight.w500,
              color: state == _StepState.pending ? TuneAITheme.textSecondary : TuneAITheme.textPrimary,
            ),
          ),
        ),
        trailing,
      ],
    );
  }
}
