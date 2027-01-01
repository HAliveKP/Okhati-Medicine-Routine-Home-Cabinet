import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../history/domain/models/dose_log.dart';
import '../../domain/models/medicine_history.dart';
import '../viewmodels/medicine_history_provider.dart';

class MedicineHistorySection extends ConsumerStatefulWidget {
  const MedicineHistorySection({super.key, required this.medicineId});
  final String medicineId;

  @override
  ConsumerState<MedicineHistorySection> createState() =>
      _MedicineHistorySectionState();
}

class _MedicineHistorySectionState extends ConsumerState<MedicineHistorySection>
    with WidgetsBindingObserver {
  late DateTime month;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider).now();
    month = DateTime(now.year, now.month);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(medicineHistoryProvider(widget.medicineId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(medicineHistoryProvider(widget.medicineId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.medicineHistoryTitle, style: AppTypography.title),
        history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => TextButton(
            onPressed: () =>
                ref.invalidate(medicineHistoryProvider(widget.medicineId)),
            child: Text(l10n.commonRetry),
          ),
          data: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.medicineHistoryAdherence(
                  data.adherence.toStringAsFixed(1),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: l10n.medicineHistoryPreviousMonth,
                    onPressed: () => setState(
                      () => month = DateTime(month.year, month.month - 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(DateFormat.yMMMM(l10n.localeName).format(month)),
                  IconButton(
                    tooltip: l10n.medicineHistoryNextMonth,
                    onPressed: () => setState(
                      () => month = DateTime(month.year, month.month + 1),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              _Heatmap(month: month, history: data, locale: l10n.localeName),
              const SizedBox(height: 12),
              if (data.logs.isEmpty) Text(l10n.medicineHistoryEmpty),
              for (final log in data.logs)
                Card(
                  child: ListTile(
                    title: Text(
                      DateFormat.yMMMd(l10n.localeName)
                          .add_jm()
                          .format(log.scheduledAt.toLocal()),
                    ),
                    trailing: StatusChip(
                      icon: _icon(log.status),
                      label: _label(log.status, l10n),
                      color: _color(log.status),
                      backgroundColor:
                          _color(log.status).withValues(alpha: 0.12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({
    required this.month,
    required this.history,
    required this.locale,
  });
  final DateTime month;
  final MedicineHistory history;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final count = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    final grid = GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: [
        for (int i = 0; i < offset; i++) const SizedBox.shrink(),
        for (int day = 1; day <= count; day++)
          _DayCell(
            day: DateTime(month.year, month.month, day),
            logs: history.onDay(DateTime(month.year, month.month, day)),
            locale: locale,
          ),
      ],
    );
    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < 7; i++)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DateFormat.E(locale).format(DateTime(2024, 1, i + 1)),
                  ),
                ),
              ),
          ],
        ),
        grid,
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.logs, required this.locale});
  final DateTime day;
  final List<DoseLog> logs;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final counts = <DoseStatus, int>{};
    for (final log in logs) {
      counts.update(log.status, (n) => n + 1, ifAbsent: () => 1);
    }
    final dominant = counts.isEmpty
        ? null
        : counts.entries
            .reduce(
              (a, b) => a.value >= b.value ? a : b,
            )
            .key;
    final description = counts.entries
        .map((entry) => '${_label(entry.key, l10n)}: ${entry.value}')
        .join(', ');
    return Semantics(
      label: '${DateFormat.yMMMd(locale).format(day)} $description',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dominant == null
                ? AppColors.surface
                : _color(dominant).withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.line),
          ),
          child: Center(child: Text(DateFormat('d', locale).format(day))),
        ),
      ),
    );
  }
}

Color _color(DoseStatus status) => switch (status) {
      DoseStatus.taken => AppColors.statusGood,
      DoseStatus.missed => AppColors.statusExpired,
      _ => AppColors.statusExpiring,
    };

IconData _icon(DoseStatus status) => switch (status) {
      DoseStatus.taken => Icons.check,
      DoseStatus.missed => Icons.close,
      _ => Icons.skip_next,
    };

String _label(DoseStatus status, AppLocalizations l10n) => switch (status) {
      DoseStatus.taken => l10n.statusTaken,
      DoseStatus.missed => l10n.statusMissed,
      DoseStatus.skipped => l10n.historyStatusSkipped,
      _ => l10n.statusDue,
    };
