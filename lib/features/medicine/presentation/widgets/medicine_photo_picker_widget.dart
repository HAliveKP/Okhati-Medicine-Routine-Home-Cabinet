import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../data/medicine_photo_service.dart';

class MedicinePhotoPickerWidget extends StatefulWidget {
  final String medicineId;
  final String? initialImageUrl;
  final Function(String imageUrl)? onPhotoUploaded;
  final VoidCallback? onPhotoRemoved;
  final MedicinePhotoStorage? photoService;

  const MedicinePhotoPickerWidget({
    super.key,
    required this.medicineId,
    this.initialImageUrl,
    this.onPhotoUploaded,
    this.onPhotoRemoved,
    this.photoService,
  });

  @override
  State<MedicinePhotoPickerWidget> createState() =>
      _MedicinePhotoPickerWidgetState();
}

class _MedicinePhotoPickerWidgetState extends State<MedicinePhotoPickerWidget> {
  File? _selectedFile;
  bool _isBusy = false;
  double _uploadProgress = 0;
  String? _currentImageUrl;
  MedicinePhotoService? _defaultPhotoService;
  final ImagePicker _picker = ImagePicker();

  MedicinePhotoStorage get _photoService =>
      widget.photoService ?? (_defaultPhotoService ??= MedicinePhotoService());

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.initialImageUrl;
  }

  @override
  void didUpdateWidget(covariant MedicinePhotoPickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.medicineId != oldWidget.medicineId ||
        widget.initialImageUrl != oldWidget.initialImageUrl) {
      _currentImageUrl = widget.initialImageUrl;
      _selectedFile = null;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final t = AppLocalizations.of(context);
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;

      final pickedFile = File(picked.path);
      if (!MedicinePhotoService.validatePhoto(pickedFile)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.invalidFile)),
        );
        return;
      }

      // Copy into app storage under a unique name so it persists until save.
      final localFile = await MedicinePhotoStorage.copyToAppStorage(pickedFile);
      setState(() => _selectedFile = localFile);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.photoPickerFailed)),
        );
      }
    }
  }

  Future<void> _uploadPhoto() async {
    final selectedFile = _selectedFile;
    if (selectedFile == null || _isBusy) return;

    setState(() {
      _isBusy = true;
      _uploadProgress = 0;
    });

    try {
      final url = await _photoService.uploadAndSaveMedicinePhoto(
        medicineId: widget.medicineId,
        file: selectedFile,
        onProgress: (progress) {
          if (mounted) {
            setState(
              () => _uploadProgress = progress.clamp(0.0, 1.0).toDouble(),
            );
          }
        },
      );
      if (!mounted) return;

      setState(() {
        _currentImageUrl = url;
        _selectedFile = null;
        _isBusy = false;
        _uploadProgress = 0;
      });
      widget.onPhotoUploaded?.call(url);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).photoUploadSuccess),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _uploadProgress = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).photoUploadFailed)),
      );
    }
  }

  Future<void> _removePhoto() async {
    if (_isBusy) return;
    final selectedFile = _selectedFile;
    if (selectedFile != null) {
      setState(() => _selectedFile = null);
      return;
    }

    if (_currentImageUrl == null || _currentImageUrl!.isEmpty) return;
    setState(() => _isBusy = true);

    try {
      await _photoService.removeMedicinePhoto(medicineId: widget.medicineId);
      if (!mounted) return;

      setState(() {
        _currentImageUrl = null;
        _isBusy = false;
      });
      widget.onPhotoRemoved?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).photoRemoved)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).photoRemoveFailed)),
      );
    }
  }

  Widget _imagePlaceholder() {
    return const Center(
      child: Icon(Icons.medication_outlined, size: 48, color: Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasPhoto = _selectedFile != null ||
        (_currentImageUrl != null && _currentImageUrl!.isNotEmpty);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 160,
          height: 160,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  child: _selectedFile != null
                      ? Image.file(
                          _selectedFile!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _imagePlaceholder(),
                        )
                      : hasPhoto
                          ? Image.network(
                              _currentImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _imagePlaceholder(),
                            )
                          : _imagePlaceholder(),
                ),
              ),
              if (hasPhoto)
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton.filledTonal(
                    tooltip: t.removePhoto,
                    onPressed: _isBusy ? null : _removePhoto,
                    icon: const Icon(Icons.close),
                  ),
                ),
              if (_isBusy) const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _isBusy ? null : () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: Text(t.takePhoto),
            ),
            OutlinedButton.icon(
              onPressed: _isBusy ? null : () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: Text(t.chooseGallery),
            ),
          ],
        ),
        if (_selectedFile != null) ...[
          const SizedBox(height: 8),
          if (_isBusy) ...[
            LinearProgressIndicator(value: _uploadProgress),
            const SizedBox(height: 4),
            Text(t.uploadingPhoto((_uploadProgress * 100).round().toString())),
          ],
          FilledButton(
            onPressed: _isBusy ? null : _uploadPhoto,
            child: Text(t.selectPhoto),
          ),
        ],
      ],
    );
  }
}
