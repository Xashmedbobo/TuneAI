import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../services/api_service.dart';

class BeforeAfterScreen extends StatefulWidget {
  final CarProject project;
  final String generatedImageId;

  const BeforeAfterScreen({
    super.key,
    required this.project,
    required this.generatedImageId,
  });

  @override
  State<BeforeAfterScreen> createState() => _BeforeAfterScreenState();
}

class _BeforeAfterScreenState extends State<BeforeAfterScreen> {
  bool _showAfter = true;

  @override
  Widget build(BuildContext context) {
    final apiService = context.read<ApiService>();
    final originalUrl = apiService.getProjectImageUrl(widget.project.id);
    final generatedUrl = apiService.getGeneratedImageUrl(widget.generatedImageId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Before & After Comparison'),
      ),
      body: Column(
        children: [
          // Mode Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('ORIGINAL STOCK'),
                  selected: !_showAfter,
                  selectedColor: TuneAITheme.accentCyan,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  labelStyle: TextStyle(color: !_showAfter ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (val) {
                    if (val) setState(() => _showAfter = false);
                  },
                ),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: const Text('AI TUNED CONCEPT'),
                  selected: _showAfter,
                  selectedColor: TuneAITheme.accentCyan,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  labelStyle: TextStyle(color: _showAfter ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (val) {
                    if (val) setState(() => _showAfter = true);
                  },
                ),
              ],
            ),
          ),

          // Main Comparison Display
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  color: TuneAITheme.surfaceElevated,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Image Display
                      Image.network(
                        _showAfter ? generatedUrl : originalUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Center(
                          child: Text(
                            _showAfter ? 'AI Tuned Concept' : 'Original Stock Vehicle',
                            style: const TextStyle(color: TuneAITheme.textSecondary),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            _showAfter ? 'AFTER: AI TUNED' : 'BEFORE: ORIGINAL',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Quick Touch Toggle Instruction
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF3A4456)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => setState(() => _showAfter = !_showAfter),
                icon: const Icon(Icons.swap_horiz),
                label: Text(_showAfter ? 'HOLD TO SEE ORIGINAL' : 'SHOW AI TUNED CONCEPT'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
