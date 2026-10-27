import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/garage_provider.dart';
import '../services/api_service.dart';
import 'image_picker_screen.dart';
import 'tuning_studio_screen.dart';

class ProjectDetailScreen extends StatelessWidget {
  final CarProject project;

  const ProjectDetailScreen({super.key, required this.project});

  void _showEditDialog(BuildContext context) {
    final titleCtrl = TextEditingController(text: project.title);
    final makeCtrl = TextEditingController(text: project.make);
    final modelCtrl = TextEditingController(text: project.model);
    final yearCtrl = TextEditingController(text: project.year?.toString() ?? '');
    final notesCtrl = TextEditingController(text: project.notes ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Edit Vehicle Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Project Name')),
              const SizedBox(height: 10),
              TextField(controller: makeCtrl, decoration: const InputDecoration(labelText: 'Make')),
              const SizedBox(height: 10),
              TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Model')),
              const SizedBox(height: 10),
              TextField(controller: yearCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Year')),
              const SizedBox(height: 10),
              TextField(controller: notesCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Build Notes')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              await context.read<GarageProvider>().updateProject(
                project.id,
                title: titleCtrl.text,
                make: makeCtrl.text,
                model: modelCtrl.text,
                year: int.tryParse(yearCtrl.text),
                notes: notesCtrl.text,
              );
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('SAVE CHANGES'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Delete Vehicle?'),
        content: Text('Are you sure you want to remove "${project.title}" from your garage? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('CANCEL')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await context.read<GarageProvider>().deleteProject(project.id);
              if (context.mounted) {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              }
            },
            child: const Text('DELETE VEHICLE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apiService = context.read<ApiService>();
    final garage = context.watch<GarageProvider>();

    // Get latest state of this project
    final currentProject = garage.projects.firstWhere((p) => p.id == project.id, orElse: () => project);

    return Scaffold(
      appBar: AppBar(
        title: Text(currentProject.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle Image View
            Container(
              height: 220,
              width: double.infinity,
              color: TuneAITheme.surfaceElevated,
              child: currentProject.hasOriginalImage
                  ? Image.network(
                      apiService.getProjectImageUrl(currentProject.id),
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => const Center(
                        child: Icon(Icons.directions_car, size: 54, color: TuneAITheme.textSecondary),
                      ),
                    )
                  : Center(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ImagePickerScreen(project: currentProject)),
                          );
                        },
                        icon: const Icon(Icons.add_a_photo),
                        label: const Text('UPLOAD VEHICLE PHOTO'),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        currentProject.displayName,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: Icon(currentProject.hasOriginalImage ? Icons.photo_camera : Icons.add_a_photo, color: TuneAITheme.accentCyan),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ImagePickerScreen(project: currentProject)),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: Color(0xFF2C3240)),
                  const SizedBox(height: 12),

                  _buildDetailRow('Project ID', currentProject.id),
                  _buildDetailRow('Manufacturer / Make', currentProject.make),
                  _buildDetailRow('Model', currentProject.model),
                  _buildDetailRow('Year of Production', currentProject.year?.toString() ?? 'N/A'),
                  _buildDetailRow('Storage Status', currentProject.hasOriginalImage ? 'Photo stored in SQL Server (VARBINARY)' : 'Metadata only'),
                  _buildDetailRow('Archived', currentProject.isArchived ? 'Yes' : 'No'),

                  if (currentProject.notes != null && currentProject.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('Build Notes:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: TuneAITheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(currentProject.notes!, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                    ),
                  ],

                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TuningStudioScreen(project: currentProject)),
                        );
                      },
                      icon: const Icon(Icons.tune),
                      label: const Text('OPEN IN TUNING STUDIO'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
