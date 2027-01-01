import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../domain/repositories/account_deletion_repository.dart';
import '../account_deletion_provider.dart';

class DeleteAccountView extends ConsumerStatefulWidget {
  const DeleteAccountView({super.key});

  @override
  ConsumerState<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends ConsumerState<DeleteAccountView> {
  bool _understands = false;
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AccountDeletionRepository repository =
        ref.read(accountDeletionRepositoryProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: AppTopBar(
                title: l10n.deleteAccountTitle,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.settings),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(
                          color: AppColors.statusExpiringBackground,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_forever_outlined,
                          size: 44,
                          color: AppColors.statusExpiring,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    Text(
                      l10n.deleteAccountPermanentTitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.heading,
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      l10n.deleteAccountPermanentMessage,
                      textAlign: TextAlign.center,
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Text(
                      l10n.deleteAccountDesc,
                      textAlign: TextAlign.center,
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Material(
                      color: AppColors.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.line),
                      ),
                      child: CheckboxListTile(
                        value: _understands,
                        onChanged: _isDeleting
                            ? null
                            : (value) => setState(
                                  () => _understands = value ?? false,
                                ),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.primary,
                        title: Text(
                          l10n.deleteAccountCheckbox,
                          style: AppTypography.body,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: FilledButton.icon(
                        onPressed: _understands && !_isDeleting
                            ? () => _beginDeletion(repository, l10n)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.statusExpiring,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.line,
                          minimumSize: const Size.fromHeight(60),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _isDeleting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.delete_outline),
                        label: Text(
                          _isDeleting
                              ? l10n.deleteAccountWorking
                              : l10n.settingsDeleteAccount,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton(
                        onPressed: _isDeleting
                            ? null
                            : () => context.go(AppRoutes.settings),
                        child: Text(l10n.commonCancel),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _beginDeletion(
    AccountDeletionRepository repository,
    AppLocalizations l10n,
  ) async {
    if (!_understands || _isDeleting) return;
    if (!await _confirmDeletion(l10n, finalConfirmation: false)) return;
    if (!mounted) return;
    if (!await _confirmDeletion(l10n, finalConfirmation: true)) return;
    if (!mounted) return;

    String? password;
    if (repository.requiresPasswordReauthentication) {
      password = await _requestPassword(l10n);
      if (!mounted) return;
      if (password == null) return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isDeleting = true);
    try {
      await repository.deleteAccount(password: password);
      if (!mounted) return;
      context.go(AppRoutes.signIn);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountSuccess)),
      );
    } on AccountDeletionException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(_failureMessage(error.failure, l10n))),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountFailure)),
      );
    }
  }

  Future<bool> _confirmDeletion(
    AppLocalizations l10n, {
    required bool finalConfirmation,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(
          finalConfirmation
              ? l10n.deleteAccountConfirmAgainTitle
              : l10n.deleteAccountConfirm,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              finalConfirmation
                  ? l10n.deleteAccountConfirmAgainMessage
                  : l10n.deleteAccountPermanentMessage,
            ),
            if (finalConfirmation) ...[
              const SizedBox(height: 8),
              Text(
                Localizations.localeOf(dialogContext).languageCode == 'ne'
                    ? 'पुष्टि गर्न बटन थिच्नुहोस् वा थिचिराख्नुहोस्।'
                    : 'Tap or hold the button to confirm.',
                style: AppTypography.meta,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.statusExpiring,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            onLongPress: finalConfirmation
                ? () => Navigator.of(dialogContext).pop(true)
                : null,
            child: Text(
              finalConfirmation
                  ? l10n.deleteAccountFinalAction
                  : l10n.deleteAccountProceed,
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<String?> _requestPassword(AppLocalizations l10n) async {
    final TextEditingController controller = TextEditingController();
    final String? password = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountPasswordPrompt),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText: l10n.deleteAccountPassword,
          ),
          onSubmitted: (value) {
            if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                Navigator.of(dialogContext).pop(controller.text);
              }
            },
            child: Text(l10n.deleteAccountProceed),
          ),
        ],
      ),
    );
    controller.dispose();
    if (password == null) return null;
    if (password.isEmpty) {
      _showMessage(l10n.deleteAccountPasswordRequired);
      return null;
    }
    return password;
  }

  String _failureMessage(
    AccountDeletionFailure failure,
    AppLocalizations l10n,
  ) =>
      switch (failure) {
        AccountDeletionFailure.signedOut => l10n.deleteAccountSignInRequired,
        AccountDeletionFailure.transferFamilyOwnership =>
          l10n.deleteAccountTransferOwnership,
        AccountDeletionFailure.reauthenticationRequired =>
          l10n.deleteAccountNeedsRecentLogin,
        AccountDeletionFailure.failed => l10n.deleteAccountFailure,
      };

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
