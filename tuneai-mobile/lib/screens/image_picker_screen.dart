import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../providers/garage_provider.dart';

class ImagePickerScreen extends StatefulWidget {
  final CarProject project;

  const ImagePickerScreen({super.key, required this.project});

  @override
  State<ImagePickerScreen> createState() => _ImagePickerScreenState();
}

class _ImagePickerScreenState extends State<ImagePickerScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _selectedBytes;
  String? _filename;
  bool _isUploading = false;
  String? _errorMessage;

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _errorMessage = null;
    });

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 30 * 1024 * 1024) {
          setState(() => _errorMessage = 'Image size exceeds maximum limit of 30 MB.');
          return;
        }

        setState(() {
          _selectedBytes = bytes;
          _filename = file.name;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Could not access image: $e');
    }
  }

  Future<void> _uploadImage() async {
    if (_selectedBytes == null || _filename == null) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    final garage = context.read<GarageProvider>();
    final success = await garage.uploadProjectPhoto(widget.project.id, _selectedBytes!, _filename!);

    if (mounted) {
      setState(() => _isUploading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle image uploaded successfully!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop();
      } else {
        setState(() => _errorMessage = garage.errorMessage ?? 'Upload failed.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Vehicle Photo • ${widget.project.title}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Source Vehicle Image',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'For best results, use a clear side or 3/4 front angle of your car under good lighting.',
              style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Image Preview Box
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedBytes != null ? TuneAITheme.accentCyan : const Color(0xFF323846),
                  width: 1.5,
                ),
              ),
              child: _selectedBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.memory(_selectedBytes!, fit: BoxFit.cover),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_photo_alternate_outlined, size: 56, color: TuneAITheme.textSecondary),
                        const SizedBox(height: 12),
                        const Text('No new image selected', style: TextStyle(color: TuneAITheme.textSecondary)),
                        if (widget.project.hasOriginalImage) ...[
                          const SizedBox(height: 6),
                          const Text('(Existing photo is currently stored in SQL Server)', style: TextStyle(color: TuneAITheme.accentCyan, fontSize: 11)),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 20),

            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red),
                ),
                child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),

            // Picker Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF3A4456)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('CAMERA'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF3A4456)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('GALLERY'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Upload Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: (_selectedBytes == null || _isUploading) ? null : _uploadImage,
                icon: _isUploading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.cloud_upload),
                label: Text(_isUploading ? 'STORING IN DATABASE...' : 'SAVE VEHICLE PHOTO'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
