import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/medicine_package_parser.dart';
import '../viewmodels/medicine_entry_provider.dart';
import '../viewmodels/package_scan_view_model.dart';

class ScanView extends ConsumerStatefulWidget {
  const ScanView({super.key});

  @override
  ConsumerState<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends ConsumerState<ScanView>
    with WidgetsBindingObserver {
  late final PackageScanViewModel model;

  @override
  void initState() {
    super.initState();
    model = ref.read(packageScanProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(model.start());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(model.start());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(model.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> capture() async {
    final MedicinePackageDraft? draft = await model.capture();
    if (!mounted || draft == null) return;
    ref.read(medicineEntryViewModelProvider.notifier).applyScanDraft(draft);
    context.go(AppRoutes.scanConfirm);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(packageScanProvider);
    final camera = model.camera;
    final message = switch (state.status) {
      PackageScanStatus.denied => l10n.scanPermissionDenied,
      PackageScanStatus.unavailable => l10n.scanCameraUnavailable,
      PackageScanStatus.noText => l10n.scanNoText,
      PackageScanStatus.error => l10n.scanFailed,
      _ => null,
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.addMedicine);
      },
      child: Scaffold(
        backgroundColor: AppColors.textPrimary,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageInset),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      color: AppColors.surface,
                      tooltip: l10n.commonClose,
                      onPressed: () => context.go(AppRoutes.addMedicine),
                      icon: const Icon(Icons.close),
                    ),
                    Expanded(
                      child: Text(
                        l10n.scanTitle,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: AppColors.surface),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: message != null
                        ? Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.surface),
                          )
                        : camera != null &&
                                camera.value.isInitialized &&
                                state.status == PackageScanStatus.ready
                            ? AspectRatio(
                                aspectRatio: 1 / camera.value.aspectRatio,
                                child: CameraPreview(camera),
                              )
                            : const CircularProgressIndicator(),
                  ),
                ),
                if (message != null)
                  AppButton(text: l10n.commonRetry, onPressed: model.retry)
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: l10n.scanFlash,
                        onPressed: state.status == PackageScanStatus.ready
                            ? model.toggleFlash
                            : null,
                        icon: Icon(
                          state.flash ? Icons.flash_on : Icons.flash_off,
                          color: AppColors.surface,
                        ),
                      ),
                      IconButton.filled(
                        tooltip: l10n.scanCapture,
                        onPressed: state.status == PackageScanStatus.ready
                            ? capture
                            : null,
                        icon: const Icon(Icons.camera_alt),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.m),
                TextButton(
                  onPressed: state.status == PackageScanStatus.processing
                      ? null
                      : () => context.go(AppRoutes.addMedicine),
                  child: Text(
                    l10n.scanManualEntry,
                    style: const TextStyle(color: AppColors.surface),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
