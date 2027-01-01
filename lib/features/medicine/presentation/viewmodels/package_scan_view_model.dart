import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/package_text_recognizer.dart';
import '../../domain/medicine_package_parser.dart';

enum PackageScanStatus {
  loading,
  ready,
  denied,
  unavailable,
  noText,
  error,
  processing
}

class PackageScanState {
  const PackageScanState(this.status, {this.flash = false});
  final PackageScanStatus status;
  final bool flash;
}

final packageScanProvider =
    StateNotifierProvider.autoDispose<PackageScanViewModel, PackageScanState>(
  (ref) => PackageScanViewModel(PackageTextRecognizer()),
);

class PackageScanViewModel extends StateNotifier<PackageScanState> {
  PackageScanViewModel(this._recognizer)
      : super(const PackageScanState(PackageScanStatus.loading));

  final PackageTextRecognizer _recognizer;
  CameraController? camera;
  bool _starting = false;
  bool _closed = false;

  Future<void> start() async {
    if (_closed || _starting || camera != null) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      state = const PackageScanState(PackageScanStatus.unavailable);
      return;
    }
    _starting = true;
    state = const PackageScanState(PackageScanStatus.loading);
    CameraController? next;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!_closed) {
          state = const PackageScanState(PackageScanStatus.unavailable);
        }
        return;
      }
      final description = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      next = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await next.initialize();
      if (_closed) {
        await next.dispose();
        return;
      }
      camera = next;
      state = const PackageScanState(PackageScanStatus.ready);
    } on CameraException catch (error) {
      await next?.dispose();
      if (!_closed) {
        final denied = error.code.startsWith('CameraAccessDenied');
        state = PackageScanState(
          denied ? PackageScanStatus.denied : PackageScanStatus.error,
        );
      }
    } catch (_) {
      await next?.dispose();
      if (!_closed) state = const PackageScanState(PackageScanStatus.error);
    } finally {
      _starting = false;
    }
  }

  Future<void> toggleFlash() async {
    final current = camera;
    if (current == null || state.status != PackageScanStatus.ready) return;
    try {
      final enabled = !state.flash;
      await current.setFlashMode(enabled ? FlashMode.torch : FlashMode.off);
      if (!_closed) {
        state = PackageScanState(PackageScanStatus.ready, flash: enabled);
      }
    } catch (_) {
      if (!_closed) state = const PackageScanState(PackageScanStatus.error);
    }
  }

  Future<MedicinePackageDraft?> capture() async {
    final current = camera;
    if (current == null || state.status != PackageScanStatus.ready) return null;
    state = PackageScanState(PackageScanStatus.processing, flash: state.flash);
    try {
      final picture = await current.takePicture();
      final String text;
      try {
        text = await _recognizer.recognize(picture.path);
      } finally {
        final file = File(picture.path);
        try {
          await file.delete();
        } on FileSystemException {
          await file.delete();
        }
      }
      final draft = const MedicinePackageParser().parse(text);
      if (text.trim().isEmpty ||
          (draft.name.isEmpty &&
              draft.strength.isEmpty &&
              draft.form.isEmpty &&
              draft.quantity.isEmpty &&
              draft.expiry == null)) {
        if (!_closed) {
          state =
              PackageScanState(PackageScanStatus.noText, flash: state.flash);
        }
        return null;
      }
      if (!_closed) {
        state = PackageScanState(PackageScanStatus.ready, flash: state.flash);
      }
      return draft;
    } catch (_) {
      if (!_closed) state = const PackageScanState(PackageScanStatus.error);
      return null;
    }
  }

  void retry() {
    if (camera != null) {
      state = PackageScanState(PackageScanStatus.ready, flash: state.flash);
    } else {
      start();
    }
  }

  Future<void> pause() async {
    final current = camera;
    if (current == null || state.status == PackageScanStatus.processing) return;
    camera = null;
    if (!_closed) state = const PackageScanState(PackageScanStatus.loading);
    await current.dispose();
  }

  @override
  void dispose() {
    _closed = true;
    camera?.dispose();
    camera = null;
    super.dispose();
  }
}
