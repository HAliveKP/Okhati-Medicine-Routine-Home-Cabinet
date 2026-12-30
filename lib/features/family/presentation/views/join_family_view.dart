import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../viewmodels/invite_view_model.dart';

class JoinFamilyView extends ConsumerStatefulWidget {
  const JoinFamilyView({super.key});

  @override
  ConsumerState<JoinFamilyView> createState() => _JoinFamilyViewState();
}

class _JoinFamilyViewState extends ConsumerState<JoinFamilyView> {
  final TextEditingController _code = TextEditingController();
  bool _showScanner = false;
  bool _scanHandled = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final InviteState state = ref.watch(inviteViewModelProvider);
    final InviteViewModel model = ref.read(inviteViewModelProvider.notifier);
    if (state.joined) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.family);
      });
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.joinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageInset),
        children: [
          Text(l10n.joinSubtitle),
          const SizedBox(height: AppSpacing.l),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(
              labelText: l10n.joinCodeLabel,
              hintText: '000000',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          FilledButton(
            onPressed: state.isLoading
                ? null
                : () async {
                    final bool joined = await model.redeemInvite(_code.text);
                    if (!joined && mounted) setState(() {});
                  },
            child: state.isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.familyJoinFamily),
          ),
          const SizedBox(height: AppSpacing.s),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _showScanner = !_showScanner;
              _scanHandled = false;
            }),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l10n.joinScanQr),
          ),
          if (_showScanner) ...[
            const SizedBox(height: AppSpacing.m),
            SizedBox(
              height: 280,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: MobileScanner(
                  onDetect: (BarcodeCapture capture) {
                    if (_scanHandled) return;
                    String? value;
                    for (final Barcode barcode in capture.barcodes) {
                      if (barcode.rawValue != null) {
                        value = barcode.rawValue;
                        break;
                      }
                    }
                    if (value == null) return;
                    final RegExpMatch? match =
                        RegExp(r'\b\d{6}\b').firstMatch(value);
                    if (match == null) return;
                    _scanHandled = true;
                    _code.text = match.group(0)!;
                    setState(() => _showScanner = false);
                  },
                  errorBuilder:
                      (BuildContext context, MobileScannerException error) =>
                          Center(child: Text(l10n.scanPermissionDenied)),
                ),
              ),
            ),
          ],
          if (state.errorCode != null) ...[
            const SizedBox(height: AppSpacing.m),
            Text(
              _errorText(l10n, state.errorCode!),
              style: const TextStyle(color: AppColors.statusExpiring),
            ),
          ],
          const SizedBox(height: AppSpacing.m),
          Text(l10n.joinNotice),
        ],
      ),
    );
  }

  String _errorText(AppLocalizations l10n, String code) => switch (code) {
        'unauthenticated' => l10n.authSignInRequired,
        'invalid-argument' => l10n.joinInvalid,
        'not-found' => l10n.joinCodeNotFound,
        'deadline-exceeded' => l10n.joinCodeExpired,
        'already-exists' => l10n.joinCodeUsed,
        'resource-exhausted' => l10n.joinRateLimited,
        'failed-precondition' => l10n.joinAlreadyMember,
        'unavailable' => l10n.authNetworkError,
        _ => l10n.authGenericError,
      };
}
