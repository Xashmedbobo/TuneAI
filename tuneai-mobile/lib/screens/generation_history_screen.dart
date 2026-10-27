import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';
import '../providers/garage_provider.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import 'generated_result_screen.dart';

class GenerationHistoryScreen extends StatefulWidget {
  const GenerationHistoryScreen({super.key});

  @override
  State<GenerationHistoryScreen> createState() => _GenerationHistoryScreenState();
}

class _GenerationHistoryScreenState extends State<GenerationHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TuningProvider>().fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tuning = context.watch<TuningProvider>();
    final garage = context.watch<GarageProvider>();
    final apiService = context.read<ApiService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generation History'),
      ),
      body: RefreshIndicator(
        color: TuneAITheme.accentCyan,
        onRefresh: () => tuning.fetchHistory(),
        child: tuning.isLoadingHistory
            ? const Center(child: CircularProgressIndicator(color: TuneAITheme.accentCyan))
            : tuning.history.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_outlined, size: 54, color: TuneAITheme.textSecondary),
                        SizedBox(height: 12),
                        Text('No tuning generations found.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 6),
                        Text('Concepts rendered in the studio will appear here.', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: tuning.history.length,
                    itemBuilder: (context, index) {
                      final item = tuning.history[index];
                      final project = garage.projects.firstWhere(
                        (p) => p.id == item.carProjectId,
                        orElse: () => CarProject(
                          id: item.carProjectId,
                          userId: item.userId,
                          title: 'Custom Car',
                          make: 'Vehicle',
                          model: 'Build',
                          createdAtUtc: item.createdAtUtc,
                          updatedAtUtc: item.createdAtUtc,
                        ),
                      );

                      return _buildHistoryCard(item, project, apiService);
                    },
                  ),
      ),
    );
  }

  Widget _buildHistoryCard(GenerationRequest item, CarProject project, ApiService apiService) {
    final hasImage = item.isCompleted && item.generatedImageIds.isNotEmpty;
    final imageId = hasImage ? item.generatedImageIds.first : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: TuneAITheme.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
          ),
          child: hasImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    apiService.getGeneratedImageUrl(imageId!),
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(Icons.auto_awesome, color: TuneAITheme.accentCyan),
                  ),
                )
              : Icon(
                  item.isFailed ? Icons.error_outline : Icons.pending_outlined,
                  color: item.isFailed ? Colors.red : TuneAITheme.accentAmber,
                ),
        ),
        title: Text(item.style, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(project.title, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 2),
            Text(
              item.status.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: item.isCompleted ? TuneAITheme.accentCyan : (item.isFailed ? Colors.redAccent : TuneAITheme.accentAmber),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: TuneAITheme.textSecondary),
        onTap: () {
          if (hasImage) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GeneratedResultScreen(
                  project: project,
                  request: item,
                  imageId: imageId!,
                ),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Status: ${item.status}. ${item.errorMessage ?? ""}'),
                backgroundColor: TuneAITheme.surfaceElevated,
              ),
            );
          }
        },
      ),
    );
  }
}
