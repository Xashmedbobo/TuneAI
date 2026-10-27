import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../models/generation_request.dart';
import '../providers/tuning_provider.dart';
import '../services/api_service.dart';
import 'before_after_screen.dart';
import 'save_share_screen.dart';

class GeneratedResultScreen extends StatefulWidget {
  final CarProject project;
  final GenerationRequest request;
  final String imageId;

  const GeneratedResultScreen({
    super.key,
    required this.project,
    required this.request,
    required this.imageId,
  });

  @override
  State<GeneratedResultScreen> createState() => _GeneratedResultScreenState();
}

class _GeneratedResultScreenState extends State<GeneratedResultScreen> {
  bool _isFavorite = false;

  @override
  Widget build(BuildContext context) {
    final apiService = context.read<ApiService>();
    final tuning = context.read<TuningProvider>();
    final imageUrl = apiService.getGeneratedImageUrl(widget.imageId);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.project.title} • AI Concept'),
        actions: [
          IconButton(
            icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border, color: _isFavorite ? Colors.red : Colors.white),
            onPressed: () async {
              final newFav = await tuning.toggleFavorite(widget.imageId);
              setState(() => _isFavorite = newFav);
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SaveShareScreen(project: widget.project, imageId: widget.imageId),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // High-Res Generated Image Container
            Container(
              height: 380,
              width: double.infinity,
              color: TuneAITheme.surfaceElevated,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      color: TuneAITheme.accentCyan,
                      value: progress.expectedTotalBytes != null
                          ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                          : null,
                    ),
                  );
                },
                errorBuilder: (c, e, s) => const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image_outlined, size: 48, color: TuneAITheme.textSecondary),
                      SizedBox(height: 8),
                      Text('Image rendered and saved in SQL Server', style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
                    ],
                  ),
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
                        widget.request.style,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: TuneAITheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: TuneAITheme.accentCyan.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          widget.request.resolution,
                          style: const TextStyle(color: TuneAITheme.accentCyan, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.project.displayName} Concept',
                    style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  if (widget.request.targetParts != null) ...[
                    const Text('Modifications Applied:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(widget.request.targetParts!, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 13)),
                    const SizedBox(height: 16),
                  ],

                  // Action Buttons
                  Row(
                    children: [
                      if (widget.project.hasOriginalImage)
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFF3A4456)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BeforeAfterScreen(
                                    project: widget.project,
                                    generatedImageId: widget.imageId,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.compare_arrows),
                            label: const Text('COMPARE BEFORE/AFTER'),
                          ),
                        ),
                      if (widget.project.hasOriginalImage) const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SaveShareScreen(project: widget.project, imageId: widget.imageId),
                              ),
                            );
                          },
                          icon: const Icon(Icons.download),
                          label: const Text('SAVE & SHARE'),
                        ),
                      ),
                    ],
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
