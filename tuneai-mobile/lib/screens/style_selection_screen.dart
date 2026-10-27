import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/tuning_provider.dart';

class StyleSelectionScreen extends StatelessWidget {
  const StyleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Tuning Aesthetic'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: tuning.styles.length,
        itemBuilder: (context, index) {
          final style = tuning.styles[index];
          final isSelected = tuning.selectedStyle?.id == style.id;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isSelected ? TuneAITheme.accentCyan : const Color(0xFF2C3240),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                tuning.setStyle(style);
                Navigator.of(context).pop();
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected ? TuneAITheme.accentCyan.withValues(alpha: 0.2) : TuneAITheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getStyleIcon(style.id),
                        color: isSelected ? TuneAITheme.accentCyan : Colors.white70,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(style.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: TuneAITheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(style.category, style: const TextStyle(color: TuneAITheme.accentAmber, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            style.description,
                            style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const Icon(Icons.check_circle, color: TuneAITheme.accentCyan),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getStyleIcon(String id) {
    switch (id.toLowerCase()) {
      case 'sport':
        return Icons.speed;
      case 'luxury':
        return Icons.diamond_outlined;
      case 'black_edition':
        return Icons.dark_mode_outlined;
      case 'racing':
        return Icons.sports_motorsports_outlined;
      case 'jdm':
        return Icons.local_fire_department_outlined;
      case 'stance':
        return Icons.tune;
      case 'offroad':
        return Icons.terrain;
      case 'restomod':
        return Icons.history_edu;
      case 'cyberpunk':
        return Icons.electric_bolt;
      default:
        return Icons.auto_awesome;
    }
  }
}
