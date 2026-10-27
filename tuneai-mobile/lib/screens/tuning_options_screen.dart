import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/tuning_provider.dart';

class TuningOptionsScreen extends StatelessWidget {
  const TuningOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Target Body Parts'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          const Text(
            'Select Modifications to Apply',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'The AI will prioritize these components while preserving original vehicle geometry and proportions.',
            style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ...TuneAIConstants.tuningParts.map((part) {
            final isSelected = tuning.selectedParts.contains(part);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                value: isSelected,
                activeColor: TuneAITheme.accentCyan,
                checkColor: Colors.black,
                title: Text(part, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                subtitle: Text(_getPartDescription(part), style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
                secondary: Icon(_getPartIcon(part), color: isSelected ? TuneAITheme.accentCyan : TuneAITheme.textSecondary),
                onChanged: (_) => tuning.togglePart(part),
              ),
            );
          }),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('CONFIRM (${tuning.selectedParts.length} PARTS SELECTED)'),
            ),
          ),
        ],
      ),
    );
  }

  String _getPartDescription(String part) {
    switch (part) {
      case 'Widebody Fenders':
        return 'Custom flared wheel arches with aerodynamic ventilation';
      case 'Carbon Fiber Splitter':
        return 'Low-profile front lip with tie-rods and side winglets';
      case 'GT Rear Wing':
        return 'High-downforce carbon swan-neck racing wing';
      case 'Custom Forged Wheels':
        return 'Lightweight concave forged wheels with low profile tires';
      case 'Underglow & Headlights':
        return 'Custom LED halos and neon under-chassis illumination';
      case 'Custom Livery & Decals':
        return 'Motorsport racing stripes, sponsor decals and graphics';
      case 'Vented Carbon Hood':
        return 'Heat extraction louvers and exposed carbon fiber weave';
      default:
        return 'Custom styling modification';
    }
  }

  IconData _getPartIcon(String part) {
    switch (part) {
      case 'Widebody Fenders':
        return Icons.linear_scale;
      case 'Carbon Fiber Splitter':
        return Icons.expand_more;
      case 'GT Rear Wing':
        return Icons.flight_takeoff;
      case 'Custom Forged Wheels':
        return Icons.album_outlined;
      case 'Underglow & Headlights':
        return Icons.lightbulb_outline;
      case 'Custom Livery & Decals':
        return Icons.brush_outlined;
      case 'Vented Carbon Hood':
        return Icons.grid_view;
      default:
        return Icons.build_circle_outlined;
    }
  }
}
