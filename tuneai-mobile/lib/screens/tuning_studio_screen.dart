import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/auth_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import '../widgets/authenticated_image.dart';
import 'generation_progress_screen.dart';
import 'image_picker_screen.dart';
import 'prompt_input_screen.dart';
import 'purchase_credits_screen.dart';
import 'style_selection_screen.dart';
import 'tuning_options_screen.dart';

class TuningStudioScreen extends StatelessWidget {
  final CarProject project;

  const TuningStudioScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();
    final auth = context.watch<AuthProvider>();
    final apiService = context.read<ApiService>();

    final hasCredits = (auth.currentUser?.availableCredits ?? 0) >= 1;

    return Scaffold(
      appBar: AppBar(
        title: Text('${project.title} • Studio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_a_photo_outlined),
            tooltip: 'Update Vehicle Photo',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ImagePickerScreen(project: project)),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle Hero / Photo Preview Banner
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        height: 180,
                        width: double.infinity,
                        color: TuneAITheme.surfaceElevated,
                        child: project.hasOriginalImage
                            ? AuthenticatedImage(
                                imageUrl: apiService.getProjectImageUrl(project.id),
                                fit: BoxFit.cover,
                                fallbackLabel: 'Vehicle Preview',
                              )
                            : _buildPlaceholderVehicle(),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                project.hasOriginalImage ? Icons.check_circle : Icons.warning_amber,
                                color: project.hasOriginalImage ? TuneAITheme.accentCyan : TuneAITheme.accentAmber,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                project.hasOriginalImage ? 'SOURCE PHOTO ATTACHED' : 'CONCEPT MODE (NO PHOTO)',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(project.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(project.displayName, style: const TextStyle(color: TuneAITheme.textSecondary)),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ImagePickerScreen(project: project)),
                            );
                          },
                          icon: const Icon(Icons.camera_alt, size: 16),
                          label: Text(project.hasOriginalImage ? 'CHANGE PHOTO' : 'ADD PHOTO'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Step 1: Style Selection
            _buildSectionHeader(
              title: '1. Tuning Aesthetic',
              actionLabel: 'VIEW ALL',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StyleSelectionScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceDark,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2C3240)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: TuneAITheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: TuneAITheme.accentCyan),
                    ),
                    child: const Icon(Icons.style, color: TuneAITheme.accentCyan),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tuning.selectedStyle?.name ?? 'Cyberpunk Neon',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tuning.selectedStyle?.description ?? 'Futuristic automotive aesthetic',
                          style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const StyleSelectionScreen()),
                      );
                    },
                    child: const Text('CHANGE', style: TextStyle(color: TuneAITheme.accentCyan, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Step 2: Custom Tuning Options / Body Parts
            _buildSectionHeader(
              title: '2. Target Body Parts & Aerodynamics',
              actionLabel: 'CONFIGURE',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TuningOptionsScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tuning.selectedParts.map((part) {
                return Chip(
                  backgroundColor: TuneAITheme.surfaceElevated,
                  label: Text(part, style: const TextStyle(fontSize: 12, color: Colors.white)),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () => tuning.togglePart(part),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Step 3: Custom Prompt Vision
            _buildSectionHeader(
              title: '3. Custom AI Prompt / Instructions',
              actionLabel: 'EDIT',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PromptInputScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PromptInputScreen()),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: TuneAITheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF323846)),
                ),
                child: Text(
                  tuning.customPrompt.isNotEmpty
                      ? tuning.customPrompt
                      : 'Tap to customize details (e.g. low ride height, deep dish titanium wheels, matte carbon fiber finish, neon rain reflections)...',
                  style: TextStyle(
                    color: tuning.customPrompt.isNotEmpty ? Colors.white : TuneAITheme.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: hasCredits
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GenerationProgressScreen(project: project),
                          ),
                        );
                      }
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PurchaseCreditsScreen()),
                        );
                      },
                icon: Icon(hasCredits ? Icons.auto_awesome : Icons.bolt),
                label: Text(
                  hasCredits ? 'RENDER AI TUNING (1 CREDIT)' : 'PURCHASE CREDITS TO TUNE',
                  style: const TextStyle(letterSpacing: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderVehicle() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_car_filled, size: 50, color: TuneAITheme.textSecondary),
          SizedBox(height: 8),
          Text('No vehicle photo uploaded', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({required String title, required String actionLabel, required VoidCallback onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel, style: const TextStyle(color: TuneAITheme.accentCyan, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
