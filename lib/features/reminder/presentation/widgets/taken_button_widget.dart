import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:okhati/l10n/app_localizations.dart';

class TakenButtonWidget extends StatefulWidget {
  final String doseId;
  final String medicineId;
  final String profileId;
  final VoidCallback? onTaken;

  const TakenButtonWidget({
    super.key,
    required this.doseId,
    required this.medicineId,
    required this.profileId,
    this.onTaken,
  });

  @override
  State<TakenButtonWidget> createState() => _TakenButtonWidgetState();
}

class _TakenButtonWidgetState extends State<TakenButtonWidget> with SingleTickerProviderStateMixin {
  bool _isTaken = false;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _markAsTaken() async {
    if (_isTaken || _isLoading) return;
    final t = AppLocalizations.of(context)!;

    setState(() => _isLoading = true);
    _animController.forward().then((_) => _animController.reverse());

    try {
      await FirebaseFirestore.instance.collection('doseLogs').add({
        'profileId': widget.profileId,
        'medicineId': widget.medicineId,
        'doseId': widget.doseId,
        'status': 'taken',
        'scheduledAt': FieldValue.serverTimestamp(),
        'loggedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _isTaken = true;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.doseTakenSuccess),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      widget.onTaken?.call();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return ScaleTransition(
      scale: _scaleAnim,
      child: SizedBox(
        width: double.infinity,
        height: 64,
        child: FilledButton.icon(
          onPressed: _isTaken || _isLoading ? null : _markAsTaken,
          style: FilledButton.styleFrom(
            backgroundColor: _isTaken ? Colors.green : Theme.of(context).colorScheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Icon(
                  _isTaken ? Icons.check_circle : Icons.done_all,
                  size: 28,
                ),
          label: Text(
            _isTaken ? t.statusTaken : t.buttonTaken,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
        ),
      ),
    );
  }
}
