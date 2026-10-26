import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import 'tuning_studio_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Demonstration projects for initial application foundation
  final List<CarProject> _projects = [
    CarProject(
      id: 'demo-1',
      userId: 'user-default',
      title: 'Midnight GT-R Build',
      make: 'Nissan',
      model: 'Skyline GT-R R34',
      year: 1999,
      notes: 'Twin turbo setup with widebody carbon kit concept.',
      createdAtUtc: DateTime.now().subtract(const Duration(days: 2)),
      updatedAtUtc: DateTime.now().subtract(const Duration(hours: 4)),
    ),
    CarProject(
      id: 'demo-2',
      userId: 'user-default',
      title: 'Track Porsche 911',
      make: 'Porsche',
      model: '911 GT3 RS',
      year: 2023,
      notes: 'Aerodynamic track aero tuning and lightweight forged wheels.',
      createdAtUtc: DateTime.now().subtract(const Duration(days: 5)),
      updatedAtUtc: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  void _showAddProjectDialog() {
    final titleController = TextEditingController();
    final makeController = TextEditingController();
    final modelController = TextEditingController();
    final yearController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: TuneAITheme.surfaceElevated,
        title: const Text('New Car Project'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Project Title', hintText: 'e.g. Neo Supra Concept'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeController,
                decoration: const InputDecoration(labelText: 'Make', hintText: 'e.g. Toyota'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: modelController,
                decoration: const InputDecoration(labelText: 'Model', hintText: 'e.g. GR Supra'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Year', hintText: 'e.g. 2024'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: TuneAITheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty && makeController.text.isNotEmpty) {
                final newProject = CarProject(
                  id: 'local-${DateTime.now().millisecondsSinceEpoch}',
                  userId: 'user-default',
                  title: titleController.text,
                  make: makeController.text,
                  model: modelController.text,
                  year: int.tryParse(yearController.text),
                  createdAtUtc: DateTime.now(),
                  updatedAtUtc: DateTime.now(),
                );

                setState(() {
                  _projects.insert(0, newProject);
                });
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Create Project'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.speed, color: TuneAITheme.accentCyan),
            const SizedBox(width: 8),
            Text(TuneAIConstants.appName),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: TuneAITheme.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: TuneAITheme.accentAmber.withValues(alpha: 0.5)),
            ),
            child: const Row(
              children: [
                Icon(Icons.bolt, color: TuneAITheme.accentAmber, size: 18),
                SizedBox(width: 4),
                Text(
                  '10 Credits',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: TuneAITheme.accentAmber),
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E2638), Color(0xFF14171F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2E384D)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Design Your Dream Machine',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Upload your car, choose custom aerodynamics, widebody kits, wheels, and render hyper-realistic AI tuning.',
                  style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _showAddProjectDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('START NEW PROJECT'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section Title
          const Text(
            'Active Car Projects',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),

          if (_projects.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text('No car projects created yet.', style: TextStyle(color: TuneAITheme.textSecondary)),
              ),
            )
          else
            ..._projects.map(
              (project) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: TuneAITheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.directions_car, color: TuneAITheme.accentCyan),
                  ),
                  title: Text(project.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${project.year ?? ''} ${project.make} ${project.model}'.trim(),
                    style: const TextStyle(color: TuneAITheme.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: TuneAITheme.textSecondary),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TuningStudioScreen(project: project),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
