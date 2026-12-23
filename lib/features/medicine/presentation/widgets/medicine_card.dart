import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/constants/sizes.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import 'medicine_status_chip.dart';

/// Medicine-specific row card, composed from the shared AppCard primitive.
class MedicineCard extends ConsumerWidget {
  const MedicineCard({super.key, required this.medicine, this.onTap});

  final Medicine medicine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    ref.watch(expiryDayProvider);
    final expiry = expiryStatus(
      expiryDate: medicine.expiryDate,
      now: ref.watch(clockProvider).now(),
      warningDays: ref.watch(expiryWarningDaysProvider),
    );
    final String condition = medicine.allConditionTags.join(', ');
    final String subtitle = condition.isEmpty
        ? l10n.medicineCardSubtitleNoCondition(medicine.strength)
        : l10n.medicineCardSubtitle(medicine.strength, condition);
    final String meta = l10n.medicineCardMeta(
      medicine.quantity,
      dmY(medicine.expiryDate),
    );

    return AppCard(
      onTap: onTap,
      semanticLabel: l10n.medicineCardAccessibility(
        medicine.name,
        subtitle,
        medicine.status.label(l10n),
      ),
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _MedicinePhoto(medicine: medicine),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  medicine.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MedicineStatusChip(status: expiry),
              if (medicine.status == MedicineStatus.lowStock ||
                  medicine.status == MedicineStatus.completed)
                MedicineStatusChip(status: medicine.status),
            ],
          ),
        ],
      ),
    );
  }
}

class _MedicinePhoto extends StatelessWidget {
  const _MedicinePhoto({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = medicine.imageUrl?.trim();
    final String? imageAsset = medicine.imageAsset?.trim();
    final String? source = imageUrl?.isNotEmpty == true ? imageUrl : imageAsset;
    final BorderRadius radius = BorderRadius.circular(AppSizes.cardRadius);
    final Widget photo;
    if (source == null || source.isEmpty) {
      photo = const _MedicinePhotoPlaceholder();
    } else {
      final Image image =
          source.startsWith('https://') || source.startsWith('http://')
              ? Image.network(
                  source,
                  width: AppSizes.medicineThumb,
                  height: AppSizes.medicineThumb,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const _MedicinePhotoPlaceholder(),
                )
              : Image.asset(
                  source,
                  width: AppSizes.medicineThumb,
                  height: AppSizes.medicineThumb,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const _MedicinePhotoPlaceholder(),
                );
      photo = image;
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: AppSizes.medicineThumb,
        height: AppSizes.medicineThumb,
        child: photo,
      ),
    );
  }
}

class _MedicinePhotoPlaceholder extends StatelessWidget {
  const _MedicinePhotoPlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.primaryTint,
        child: const Center(
          child: Icon(
            Icons.medication_outlined,
            size: AppSizes.medicineThumbIcon,
            color: AppColors.primary,
          ),
        ),
      );
}
