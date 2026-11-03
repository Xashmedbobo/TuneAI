import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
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

  static const List<_ProgressStep> _steps = [
    _ProgressStep('progressAnalyzingPhoto', Icons.photo_camera_outlined),
    _ProgressStep('progressApplyingStyle', Icons.palette_outlined),
    _ProgressStep('progressRenderingDetails', Icons.auto_awesome_outlined),
    _ProgressStep('progressSavingConcept', Icons.cloud_done_outlined),
  ];

  @override
  void initState() {
    super.initState();
    // Defer past the first frame so setState / notifyListeners are never called during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startGeneration();
    });
  }

  Future<void> _startGeneration() async {
    if (!mounted) return;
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
      final l10n = context.l10n;
      tuning.markGenerationIncomplete(
        result == null
            ? l10n.t('generationDidNotReturnCompleted')
            : l10n.t('generationFinishedWithoutImage', {'status': result.status}),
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
    final l10n = context.l10n;
    final tuning = context.watch<TuningProvider>();
    final isFailed = tuning.state == TuningState.failed;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: isFailed,
        title: Text(
          isFailed ? l10n.t('generationFailed') : l10n.t('generating'),
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: isFailed ? _buildFailure(tuning, l10n) : _buildProgress(tuning, l10n),
        ),
      ),
    );
  }

  Widget _buildProgress(TuningProvider tuning, AppLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              children: [
                const SizedBox(height: 12),
                SizedBox(
                  width: 140,
                  height: 140,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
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
                            size: 32,
                            color: TuneAITheme.primary.withValues(alpha: 0.85),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.t('percentComplete', {'percent': '$_percent'}),
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: TuneAITheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.t('tuningProjectTitle', {'title': widget.project.title}),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  tuning.selectedStyle != null
                      ? l10n.maybeTranslate(tuning.selectedStyle!.name)
                      : l10n.t('aiCustomTuning'),
                  style: GoogleFonts.outfit(
                    color: TuneAITheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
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
                const SizedBox(height: 24),
                Text(
                  l10n.t('usuallyUnderAMinute'),
                  style: GoogleFonts.outfit(color: TuneAITheme.textTertiary, fontSize: 13),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFailure(TuningProvider tuning, AppLocalizations l10n) {
    final errorText = tuning.errorMessage != null
        ? l10n.maybeTranslate(tuning.errorMessage!)
        : l10n.t('errorDuringAiProcessing');
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: TuneAITheme.danger.withValues(alpha: 0.1),
                    border: Border.all(color: TuneAITheme.danger.withValues(alpha: 0.5)),
                  ),
                  child: Icon(Icons.error_outline_rounded, size: 40, color: TuneAITheme.danger),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.t('somethingWentWrong'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  errorText,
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
                            l10n.t('creditsRefundedForAttempt'),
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
                const SizedBox(height: 28),
                PrimaryButton(
                  label: l10n.t('backToStudio'),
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
                  child: Text(l10n.retry, style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _StepState { pending, active, done }

class _ProgressStep {
  final String labelKey;
  final IconData icon;
  const _ProgressStep(this.labelKey, this.icon);
}

class _StepRow extends StatelessWidget {
  final _ProgressStep step;
  final _StepState state;

  const _StepRow({required this.step, required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
            l10n.t(step.labelKey),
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
