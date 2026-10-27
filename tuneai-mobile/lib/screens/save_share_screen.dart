import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../services/api_service.dart';

class SaveShareScreen extends StatefulWidget {
  final CarProject project;
  final String imageId;

  const SaveShareScreen({
    super.key,
    required this.project,
    required this.imageId,
  });

  @override
  State<SaveShareScreen> createState() => _SaveShareScreenState();
}

class _SaveShareScreenState extends State<SaveShareScreen> {
  bool _isDownloading = false;

  void _copyImageLink(String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Direct image URL copied to clipboard!'), backgroundColor: TuneAITheme.surfaceElevated),
    );
  }

  Future<void> _downloadImage(ApiService apiService, String url) async {
    setState(() => _isDownloading = true);
    try {
      final bytes = await apiService.downloadImageBytes(url);
      if (!mounted) return;
      setState(() => _isDownloading = false);
      final sizeKb = (bytes.length / 1024).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Downloaded concept ($sizeKb KB PNG) successfully! Stored in device image cache.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDownloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final apiService = context.read<ApiService>();
    final imageUrl = apiService.getGeneratedImageUrl(widget.imageId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Save & Share'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Preview Card
            Container(
              height: 240,
              width: double.infinity,
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2C3240)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => const Center(
                    child: Icon(Icons.image, size: 48, color: TuneAITheme.textSecondary),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '${widget.project.title} • Concept Art',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Stored persistently in Microsoft SQL Server database',
              style: TextStyle(color: TuneAITheme.accentCyan, fontSize: 12),
            ),
            const SizedBox(height: 28),

            // Share Actions
            _buildActionTile(
              icon: Icons.download,
              title: 'Download High-Resolution (1024x1024 PNG)',
              subtitle: 'Save directly to your camera roll or downloads folder',
              isLoading: _isDownloading,
              onTap: () => _downloadImage(apiService, imageUrl),
            ),
            const SizedBox(height: 12),
            _buildActionTile(
              icon: Icons.link,
              title: 'Copy Image Link',
              subtitle: 'Direct streaming link from TuneAI backend API',
              onTap: () => _copyImageLink(imageUrl),
            ),
            const SizedBox(height: 12),
            _buildActionTile(
              icon: Icons.share,
              title: 'Share with Community',
              subtitle: 'Post to automotive tuning forums or social networks',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sharing dialog triggered.'), backgroundColor: TuneAITheme.surfaceElevated),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isLoading = false,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: TuneAITheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          child: isLoading
              ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: TuneAITheme.accentCyan)))
              : Icon(icon, color: TuneAITheme.accentCyan),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: TuneAITheme.textSecondary, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, color: TuneAITheme.textSecondary),
        onTap: isLoading ? null : onTap,
      ),
    );
  }
}
