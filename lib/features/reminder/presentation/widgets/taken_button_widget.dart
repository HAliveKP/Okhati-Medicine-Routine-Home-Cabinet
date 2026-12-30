
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../history/domain/models/dose_log.dart';
import '../../../history/presentation/history_provider.dart';

class TakenButtonWidget extends ConsumerStatefulWidget {
  final String doseId;
  final String medicineId;
  final String medicineName;
  final String profileId;
  final DateTime scheduledAt;
  final Future<bool> Function()? onTaken;
  final bool showFeedback;
  final bool onDarkSurface;

  const TakenButtonWidget({
    super.key,
    required this.doseId,
    required this.medicineId,
    required this.medicineName,
    required this.profileId,
    required this.scheduledAt,
    this.onTaken,
    this.showFeedback = true,
    this.onDarkSurface = false,
  });

  @override
  ConsumerState<TakenButtonWidget> createState() => _TakenButtonWidgetState();
}

class _TakenButtonWidgetState extends ConsumerState<TakenButtonWidget>
    with SingleTickerProviderStateMixin {
  bool _isTaken = false;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Stream<DoseLog?> _doseLogStream;
  bool _animationControllerReady = false;

  @override
  void initState() {
    super.initState();
    _doseLogStream = _watchDoseLog();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    if (!_animationControllerReady || _animController.duration != duration) {
      _animController.duration = duration;
      _animationControllerReady = true;
    }
  }

  Stream<DoseLog?> _watchDoseLog() {
    return ref
        .read(historyRepositoryProvider)
        .watchDoseLog(widget.profileId, widget.doseId);
  }

  @override
  void didUpdateWidget(covariant TakenButtonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profileId != oldWidget.profileId ||
        widget.doseId != oldWidget.doseId) {
      _isTaken = false;
      _doseLogStream = _watchDoseLog();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _markAsTaken() async {
    if (_isTaken || _isLoading) return;

    setState(() => _isLoading = true);
    unawaited(HapticFeedback.lightImpact().catchError((Object _) {}));
    unawaited(_animController.forward().then((_) => _animController.reverse()));

    try {
      final bool newlyLogged = await widget.onTaken?.call() ?? false;
      if (!mounted) return;

      setState(() {
        _isTaken = true;
        _isLoading = false;
      });
      if (widget.showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newlyLogged
                  ? AppLocalizations.of(context).doseMarkedTaken
                  : AppLocalizations.of(context).doseAlreadyLogged,
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (widget.showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).commonErrorBody),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return StreamBuilder<DoseLog?>(
      stream: _doseLogStream,
      builder: (context, snapshot) {
        final isTaken = _isTaken || snapshot.data?.status == DoseStatus.taken;

        return ScaleTransition(
          scale: _scaleAnim,
          child: SizedBox(
            width: double.infinity,
            height: widget.onDarkSurface ? 48 : 72,
            child: FilledButton.icon(
              onPressed: isTaken || _isLoading || widget.onTaken == null
                  ? null
                  : _markAsTaken,
              style: FilledButton.styleFrom(
                backgroundColor: widget.onDarkSurface
                    ? Colors.white
                    : isTaken
                        ? Colors.green
                        : Theme.of(context).colorScheme.primary,
                foregroundColor: widget.onDarkSurface
                    ? Theme.of(context).colorScheme.primary
                    : null,
                minimumSize: Size.fromHeight(widget.onDarkSurface ? 48 : 72),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(widget.onDarkSurface ? 32 : 16),
                ),
              ),
              icon: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isTaken ? Icons.check_circle : Icons.done_all,
                      size: widget.onDarkSurface ? 20 : 28,
                    ),
              label: Text(
                t.doseTaken,
                style: TextStyle(
                  fontSize: widget.onDarkSurface ? 16 : 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
import 'dart:async';

