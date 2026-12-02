import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:okhati/l10n/app_localizations.dart';
import 'package:okhati/features/medicine/data/medicine_photo_service.dart';

class MedicinePhotoPickerWidget extends StatefulWidget {
  final String medicineId;
  final String? initialImageUrl;
  final Function(String imageUrl)? onPhotoUploaded;

  const MedicinePhotoPickerWidget({
    super.key,
    required this.medicineId,
    this.initialImageUrl,
    this.onPhotoUploaded,
  });

  @override
  State<MedicinePhotoPickerWidget> createState() => _MedicinePhotoPickerWidgetState();
}

class _MedicinePhotoPickerWidgetState extends State<MedicinePhotoPickerWidget> {
  File? _selectedFile;
  bool _isUploading = false;
  String? _currentImageUrl;
  final _photoService = MedicinePhotoService();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.initialImageUrl;
  }

  Future<void> _pickImage(ImageSource source) async {
    final t = AppLocalizations.of(context)!;
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      final file = File(picked.path);
      if (!_photoService.validatePhoto(file)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.invalidFile)),
          );
        }
        return;
      }
      setState(() {
        _selectedFile = file;
      });
    }
  }

  Future<void> _uploadPhoto() async {
    if (_selectedFile == null) return;
    setState(() => _isUploading = true);
    try {
      final url = await _photoService.uploadAndSaveMedicinePhoto(
        medicineId: widget.medicineId,
        file: _selectedFile!,
      );
      setState(() {
        _currentImageUrl = url;
        _selectedFile = null;
        _isUploading = false;
      });
      widget.onPhotoUploaded?.call(url);
    } catch (e) {
      setState(() => _isUploading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[400]!),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _selectedFile != null
                ? Image.file(_selectedFile!, fit: BoxFit.cover)
                : (_currentImageUrl != null && _currentImageUrl!.isNotEmpty
                    ? Image.network(_currentImageUrl!, fit: BoxFit.cover)
                    : const Icon(Icons.medication, size: 48, color: Colors.grey)),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: Text(t.takePhoto),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: Text(t.chooseGallery),
            ),
          ],
        ),
        if (_selectedFile != null) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _isUploading ? null : _uploadPhoto,
            child: _isUploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(t.selectPhoto),
          ),
        ],
      ],
    );
  }
}
