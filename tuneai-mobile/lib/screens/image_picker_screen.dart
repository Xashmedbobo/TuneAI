import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/car_project.dart';
import '../providers/garage_provider.dart';
import '../widgets/ui_kit.dart';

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
    setState(() => _errorMessage = null);
    final l10n = context.l10n;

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
          setState(() => _errorMessage = l10n.t('imageSizeExceedsLimit'));
          return;
        }

        setState(() {
          _selectedBytes = bytes;
          _filename = file.name;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = l10n.t('couldNotAccessImage', {'error': '$e'}));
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

    if (!mounted) return;
    setState(() => _isUploading = false);

    final l10n = context.l10n;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('vehicleImageUploadedSuccess'), style: GoogleFonts.outfit()),
          backgroundColor: TuneAITheme.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      setState(() => _errorMessage = garage.errorMessage ?? l10n.t('uploadFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text(l10n.t('selectPhoto'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.project.title,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: TuneAITheme.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.t('photoAngleTip'),
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SoftCard(
                    color: TuneAITheme.primary,
                    border: Border.all(color: TuneAITheme.primary),
                    onTap: () => _pickImage(ImageSource.camera),
                    child: Column(
                      children: [
                        const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 32),
                        const SizedBox(height: 8),
                        Text(
                          l10n.t('camera'),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SoftCard(
                    color: TuneAITheme.primary,
                    border: Border.all(color: TuneAITheme.primary),
                    onTap: () => _pickImage(ImageSource.gallery),
                    child: Column(
                      children: [
                        const Icon(Icons.photo_library_rounded, color: Colors.white, size: 32),
                        const SizedBox(height: 8),
                        Text(
                          l10n.t('gallery'),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SoftCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 240,
                  width: double.infinity,
                  child: _selectedBytes != null
                      ? Image.memory(_selectedBytes!, fit: BoxFit.cover)
                      : Container(
                          color: TuneAITheme.surfaceMuted,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 48,
                                color: TuneAITheme.textTertiary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.t('preview'),
                                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary),
                              ),
                              if (widget.project.hasOriginalImage) ...[
                                const SizedBox(height: 6),
                                Text(
                                  l10n.t('currentPhotoSavedOnServer'),
                                  style: GoogleFonts.outfit(
                                    color: TuneAITheme.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              SoftCard(
                color: TuneAITheme.danger.withValues(alpha: 0.08),
                border: Border.all(color: TuneAITheme.danger.withValues(alpha: 0.4)),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: TuneAITheme.danger, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.outfit(color: TuneAITheme.danger, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SectionTitle(title: l10n.t('examplePhotos')),
            const SizedBox(height: 12),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  return Container(
                    width: 88,
                    decoration: BoxDecoration(
                      color: TuneAITheme.surfaceMuted,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: TuneAITheme.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.directions_car_outlined, color: TuneAITheme.textTertiary.withValues(alpha: 0.8)),
                        const SizedBox(height: 4),
                        Text(
                          l10n.t('samplePhoto', {'index': '${index + 1}'}),
                          style: GoogleFonts.outfit(fontSize: 10, color: TuneAITheme.textTertiary),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _isUploading ? l10n.t('uploading') : l10n.t('uploadPhoto'),
              icon: Icons.cloud_upload_outlined,
              loading: _isUploading,
              onPressed: (_selectedBytes == null || _isUploading) ? null : _uploadImage,
            ),
          ],
        ),
      ),
    );
  }
}
