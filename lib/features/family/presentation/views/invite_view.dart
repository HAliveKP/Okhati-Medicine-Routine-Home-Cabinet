import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/family_member.dart';
import '../viewmodels/invite_view_model.dart';

class InviteView extends ConsumerWidget {
  const InviteView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final InviteState state = ref.watch(inviteViewModelProvider);
    final InviteViewModel model = ref.read(inviteViewModelProvider.notifier);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pageInset),
        children: [
          Text(
            l10n.inviteRoleLabel,
            style: AppTypography.title.copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.s),
          SegmentedButton<FamilyRole>(
            segments: [
              ButtonSegment(
                value: FamilyRole.viewer,
                label: Text(l10n.inviteViewer),
              ),
              ButtonSegment(
                value: FamilyRole.editor,
                label: Text(l10n.inviteEditor),
              ),
            ],
            selected: <FamilyRole>{state.role},
            onSelectionChanged: state.invite == null
                ? (Set<FamilyRole> roles) => model.selectRole(roles.first)
                : null,
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            state.role == FamilyRole.viewer
                ? l10n.inviteViewerDesc
                : l10n.inviteEditorDesc,
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.l),
          if (state.invite == null)
            FilledButton(
              onPressed: state.isLoading ? null : model.createInvite,
              child: state.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.inviteShare),
            )
          else ...[
            Center(
              child: Card(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  child: QrImageView(
                    data: state.invite!.code,
                    version: QrVersions.auto,
                    size: 196,
                    backgroundColor: AppColors.surface,
                    semanticsLabel: l10n.inviteQrSemantics,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),
            Center(
              child: SelectableText(
                state.invite!.code,
                style: AppTypography.display.copyWith(letterSpacing: 5),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: state.invite!.code),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.inviteCopied)),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: Text(l10n.inviteCopy),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            Center(
              child: Text(
                '${l10n.inviteExpiresAt} ${DateFormat.yMMMd(l10n.localeName).add_jm().format(state.invite!.expiresAt)}',
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (state.errorCode != null) ...[
            const SizedBox(height: AppSpacing.m),
            Text(
              _errorText(l10n, state.errorCode!),
              style:
                  AppTypography.body.copyWith(color: AppColors.statusExpiring),
            ),
          ],
        ],
      ),
    );
  }

  String _errorText(AppLocalizations l10n, String code) => switch (code) {
        'unauthenticated' => l10n.authSignInRequired,
        'permission-denied' => l10n.inviteOwnerOnly,
        'resource-exhausted' => l10n.inviteCreationFailed,
        _ => l10n.inviteCreationFailed,
      };
}
