import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/garage_provider.dart';
import '../services/api_service.dart';
import 'image_picker_screen.dart';
import 'project_detail_screen.dart';
import 'tuning_studio_screen.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GarageProvider>().fetchProjects();
    });
  }

  void _showAddProjectDialog() {
    final titleCtrl = TextEditingController();
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final yearCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('Add Vehicle to Garage'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Project Name', hintText: 'e.g. Midnight Supra'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeCtrl,
                decoration: const InputDecoration(labelText: 'Make', hintText: 'e.g. Toyota'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: modelCtrl,
                decoration: const InputDecoration(labelText: 'Model', hintText: 'e.g. GR Supra'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Year', hintText: 'e.g. 2024'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL', style: TextStyle(color: TuneAITheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.isNotEmpty && makeCtrl.text.isNotEmpty && modelCtrl.text.isNotEmpty) {
                final garage = context.read<GarageProvider>();
                final navigator = Navigator.of(context);
                final dialogNav = Navigator.of(ctx);

                final created = await garage.createProject(
                  title: titleCtrl.text,
                  make: makeCtrl.text,
                  model: modelCtrl.text,
                  year: int.tryParse(yearCtrl.text),
                );

                dialogNav.pop();

                if (created != null && mounted) {
                  navigator.push(
                    MaterialPageRoute(builder: (_) => ImagePickerScreen(project: created)),
                  );
                }
              }
            },
            child: const Text('CREATE VEHICLE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final garage = context.watch<GarageProvider>();
    final apiService = context.read<ApiService>();

    final filteredProjects = garage.projects.where((p) => p.isArchived == _showArchived).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Garage'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Vehicle',
            onPressed: _showAddProjectDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Active (${garage.projects.where((p) => !p.isArchived).length})'),
                  selected: !_showArchived,
                  selectedColor: TuneAITheme.accentCyan,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  labelStyle: TextStyle(color: !_showArchived ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (val) {
                    if (val) setState(() => _showArchived = false);
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Archived (${garage.projects.where((p) => p.isArchived).length})'),
                  selected: _showArchived,
                  selectedColor: TuneAITheme.accentCyan,
                  backgroundColor: TuneAITheme.surfaceElevated,
                  labelStyle: TextStyle(color: _showArchived ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (val) {
                    if (val) setState(() => _showArchived = true);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: TuneAITheme.accentCyan,
              onRefresh: () => garage.fetchProjects(),
              child: garage.isLoading
                  ? const Center(child: CircularProgressIndicator(color: TuneAITheme.accentCyan))
                  : filteredProjects.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.directions_car_outlined, size: 56, color: TuneAITheme.textSecondary),
                              const SizedBox(height: 12),
                              Text(
                                _showArchived ? 'No archived vehicles.' : 'No active vehicles in your garage.',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 16),
                              if (!_showArchived)
                                ElevatedButton.icon(
                                  onPressed: _showAddProjectDialog,
                                  icon: const Icon(Icons.add),
                                  label: const Text('ADD VEHICLE'),
                                ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16.0),
                          itemCount: filteredProjects.length,
                          itemBuilder: (context, index) {
                            final project = filteredProjects[index];
                            return _buildGarageCard(project, apiService);
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGarageCard(CarProject project, ApiService apiService) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ProjectDetailScreen(project: project)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              color: TuneAITheme.surfaceElevated,
              child: project.hasOriginalImage
                  ? Image.network(
                      apiService.getProjectImageUrl(project.id),
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => const Center(
                        child: Icon(Icons.directions_car, size: 48, color: TuneAITheme.textSecondary),
                      ),
                    )
                  : const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, size: 40, color: TuneAITheme.textSecondary),
                          SizedBox(height: 6),
                          Text('Tap to upload vehicle photo', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(project.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                        const SizedBox(height: 4),
                        Text(project.displayName, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => TuningStudioScreen(project: project)),
                      );
                    },
                    child: const Text('OPEN STUDIO', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
