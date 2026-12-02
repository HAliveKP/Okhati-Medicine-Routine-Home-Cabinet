import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:okhati/features/history/domain/models/dose_log.dart';
import 'package:okhati/features/history/presentation/history_provider.dart';
import 'package:okhati/l10n/app_localizations.dart';

class TakenButtonWidget extends ConsumerStatefulWidget {
  final String doseId;
  final String medicineId;
  final String medicineName;
  final String profileId;
  final DateTime scheduledAt;
  final VoidCallback? onTaken;

  const TakenButtonWidget({
    super.key,
    required this.doseId,
    required this.medicineId,
    required this.medicineName,
    required this.profileId,
    required this.scheduledAt,
    this.onTaken,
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
    _animController.forward().then((_) => _animController.reverse());

    try {
      await ref.read(historyRepositoryProvider).markDoseAsTaken(
            profileId: widget.profileId,
            doseId: widget.doseId,
            medicineId: widget.medicineId,
            medicineName: widget.medicineName,
            scheduledAt: widget.scheduledAt,
          );
      if (!mounted) return;

      setState(() {
        _isTaken = true;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.doseTakenSuccess),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
      widget.onTaken?.call();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.doseTakenFailed),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return StreamBuilder<DoseLog?>(
      stream: _doseLogStream,
      builder: (context, snapshot) {
        final isTaken =
            _isTaken || snapshot.data?.status == DoseStatus.taken;

        return ScaleTransition(
          scale: _scaleAnim,
          child: SizedBox(
            width: double.infinity,
            height: 72,
            child: FilledButton.icon(
              onPressed: isTaken || _isLoading ? null : _markAsTaken,
              style: FilledButton.styleFrom(
                backgroundColor: isTaken
                    ? Colors.green
                    : Theme.of(context).colorScheme.primary,
                minimumSize: const Size.fromHeight(72),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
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
                      size: 28,
                    ),
              label: Text(
                isTaken ? t.statusTaken : t.buttonTaken,
                style: const TextStyle(
                  fontSize: 20,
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
