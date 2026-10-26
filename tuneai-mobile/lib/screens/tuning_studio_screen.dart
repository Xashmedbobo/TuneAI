import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/car_project.dart';

class TuningStudioScreen extends StatefulWidget {
  final CarProject project;

  const TuningStudioScreen({super.key, required this.project});

  @override
  State<TuningStudioScreen> createState() => _TuningStudioScreenState();
}

class _TuningStudioScreenState extends State<TuningStudioScreen> {
  String _selectedStyle = TuneAIConstants.tuningStyles.first;
  final Set<String> _selectedParts = {'Widebody Fenders', 'Custom Forged Wheels'};
  final TextEditingController _promptController = TextEditingController(
    text: 'Aggressive street aerodynamic package, forged deep-dish rims, low ride height, and neon reflections.',
  );
  bool _isGenerating = false;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _onGenerateTuning() {
    setState(() {
      _isGenerating = true;
    });

    // Simulated local feedback for UI confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tuning request prepared for ${widget.project.title} ($_selectedStyle)'),
        backgroundColor: TuneAITheme.surfaceElevated,
      ),
    );

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.project.title} • AI Studio'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle Header Banner
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: TuneAITheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.directions_car_filled, color: TuneAITheme.accentCyan, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.project.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.project.year ?? ''} ${widget.project.make} ${widget.project.model}'.trim(),
                            style: const TextStyle(color: TuneAITheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Style Selector
            const Text(
              'Select Tuning Aesthetic',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TuneAIConstants.tuningStyles.map((style) {
                final isSelected = style == _selectedStyle;
                return ChoiceChip(
                  label: Text(style),
                  selected: isSelected,
                  selectedColor: TuneAITheme.accentCyan,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedStyle = style;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Target Parts Selection
            const Text(
              'Target Tuning Modifications',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TuneAIConstants.tuningParts.map((part) {
                final isSelected = _selectedParts.contains(part);
                return FilterChip(
                  label: Text(part),
                  selected: isSelected,
                  selectedColor: TuneAITheme.accentAmber.withValues(alpha: 0.25),
                  checkmarkColor: TuneAITheme.accentAmber,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedParts.add(part);
                      } else {
                        _selectedParts.remove(part);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Prompt & Guidance
            const Text(
              'Custom AI Tuning Vision',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _promptController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe aerodynamics, paint finish, stance, lighting...',
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _onGenerateTuning,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(_isGenerating ? 'PROCESSING TUNING...' : 'GENERATE AI TUNING (1 CREDIT)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
