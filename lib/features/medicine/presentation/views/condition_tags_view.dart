import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../domain/models/medicine.dart';
import '../viewmodels/medicine_details_view_model.dart';
import '../viewmodels/medicine_entry_provider.dart';
import '../viewmodels/medicine_entry_view_model.dart';
import '../widgets/condition_tag_widgets.dart';

class ConditionTagsView extends ConsumerStatefulWidget {
  const ConditionTagsView({super.key, this.medicineId});

  final String? medicineId;

  @override
  ConsumerState<ConditionTagsView> createState() => _ConditionTagsViewState();
}

class _ConditionTagsViewState extends ConsumerState<ConditionTagsView> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  List<String>? _editingTags;
  bool _isSaving = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final MedicineEntryState state = ref.watch(medicineEntryViewModelProvider);
    final MedicineEntryViewModel model = ref.read(
      medicineEntryViewModelProvider.notifier,
    );
    final MedicineDetailsState? detailsState = widget.medicineId == null
        ? null
        : ref.watch(medicineDetailsViewModelProvider(widget.medicineId!));
    final MedicineDetailsViewModel? detailsModel = widget.medicineId == null
        ? null
        : ref.read(
            medicineDetailsViewModelProvider(widget.medicineId!).notifier);
    final Medicine? editingMedicine = detailsState?.medicine;
    if (editingMedicine != null && _editingTags == null) {
      _editingTags = List<String>.of(editingMedicine.allConditionTags);
    }
    final List<String> selectedTags = widget.medicineId == null
        ? state.conditionTags
        : (_editingTags ?? const <String>[]);
    final List<ConditionTagOption> options = conditionTagOptions(l10n);
    final List<ConditionTagOption> visible = options
        .where((tag) => tag.label.toLowerCase().contains(_query.toLowerCase()))
        .toList();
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
                title: l10n.conditionTagsTitle,
                backLabel: l10n.commonBack,
                onBack: () => _back(context),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.s,
                  AppSpacing.pageInset,
                  AppSpacing.l,
                ),
                children: [
                  Text(l10n.conditionTagsSubtitle, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.l),
                  Text(l10n.conditionTagsSearch, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.s),
                  TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.conditionTagsSearch,
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.controlRadius,
                        ),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  for (final ConditionTagOption option in visible) ...[
                    ConditionTagTile(
                      option: option,
                      selected: selectedTags.contains(option.label),
                      onTap: () => _toggleTag(option.label, model),
                    ),
                    const SizedBox(height: AppSpacing.s),
                  ],
                  ConditionTagCreateButton(
                    onCreate: (value) => _toggleTag(value, model),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.pageInset),
              child: AppButton(
                text: l10n.commonDone,
                onPressed: _isSaving ||
                        (widget.medicineId != null && editingMedicine == null)
                    ? null
                    : () => _finish(context, editingMedicine, detailsModel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back(BuildContext context) {
    if (widget.medicineId == null) {
      context.go(AppRoutes.addMedicine);
    } else {
      context.pop();
    }
  }

  void _toggleTag(String value, MedicineEntryViewModel model) {
    if (widget.medicineId == null) {
      model.toggleConditionTag(value);
      return;
    }
    setState(() {
      final List<String> tags = List<String>.of(_editingTags ?? const []);
      if (!tags.remove(value)) tags.add(value);
      _editingTags = tags;
    });
  }

  Future<void> _finish(
    BuildContext context,
    Medicine? medicine,
    MedicineDetailsViewModel? detailsModel,
  ) async {
    if (medicine == null || detailsModel == null) {
      context.go(AppRoutes.addMedicine);
      return;
    }
    setState(() => _isSaving = true);
    final bool saved = await detailsModel.updateMedicine(
      medicine.copyWith(
        conditionTag: _editingTags == null || _editingTags!.isEmpty
            ? ''
            : _editingTags!.first,
        conditionTags: List<String>.of(_editingTags ?? const []),
      ),
    );
    if (!context.mounted) return;
    setState(() => _isSaving = false);
    if (saved) {
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).commonErrorBody)),
      );
    }
  }
}
