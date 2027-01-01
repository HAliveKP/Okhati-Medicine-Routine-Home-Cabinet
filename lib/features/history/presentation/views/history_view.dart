import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/di/providers.dart';
import '../../../family/presentation/views/profile_switcher.dart';
import '../../../family/presentation/active_profile_provider.dart'
    show activeProfileProvider;
import '../../domain/models/history_entry.dart';
import '../../domain/models/dose_log.dart';
import '../history_provider.dart';
import '../widgets/pdf_generator.dart';
import '../viewmodels/history_view_model.dart';
import '../widgets/history_entry_tile.dart';

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HistoryState state = ref.watch(historyViewModelProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HistoryViewModel model = ref.read(historyViewModelProvider.notifier);
    final DateTime now = ref.watch(clockProvider).now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: AppTopBar(
                title: l10n.historyTitle,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.today),
                actions: [
                  const ProfileSwitcher(),
                  IconButton(
                    onPressed: () => _exportHistory(context, ref, l10n, now),
                    tooltip: l10n.historyDownload,
                    icon: const Icon(Icons.download_outlined),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildBody(context, state, model, l10n, today),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportHistory(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    DateTime now,
  ) async {
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: today.subtract(const Duration(days: 30)),
        end: today,
      ),
    );
    if (range == null || !context.mounted) return;
    try {
      final profileId = ref.read(activeProfileIdProvider);
      final end = DateTime(range.end.year, range.end.month, range.end.day + 1)
          .subtract(const Duration(milliseconds: 1));
      final logs = await ref
          .read(historyRepositoryProvider)
          .getDoseLogs(profileId, range.start, end);
      final bytes = await generateDoseHistoryPdf(
        profileName: ref.read(activeProfileProvider)?.name ?? l10n.profileMe,
        startDate: range.start,
        endDate: range.end,
        logs: logs,
        adherencePercentage: calculateAdherence(logs),
        titleText: l10n.historyTitle,
        profileLabel: l10n.familyProfiles,
        dateRangeLabel: l10n.weeklyDateRange,
        adherenceLabel: l10n.historyAdherence,
        tableDateHeader: l10n.lockDate,
        tableTimeHeader: l10n.lockTime,
        tableMedicineHeader: l10n.alarmMedicine,
        tableStatusHeader: 'Status',
        footerText: 'Okhati',
        statusLabels: {
          DoseStatus.taken: l10n.historyStatusTaken,
          DoseStatus.missed: l10n.historyStatusMissed,
          DoseStatus.skipped: l10n.historyStatusSkipped,
          DoseStatus.snoozed: l10n.historyStatusDue,
        },
      );
      if (!context.mounted) return;
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name:
            'okhati_history_${DateFormat('yyyyMMdd').format(range.start)}.pdf',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.commonErrorBody)),
        );
      }
    }
  }

  Widget _buildBody(
    BuildContext context,
    HistoryState state,
    HistoryViewModel model,
    AppLocalizations l10n,
    DateTime today,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.commonErrorTitle, style: AppTypography.title),
            const SizedBox(height: AppSpacing.s),
            Text(l10n.commonErrorBody, style: AppTypography.body),
            const SizedBox(height: AppSpacing.m),
            FilledButton(
              onPressed: model.load,
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      );
    }

    final Map<DateTime, List<HistoryEntry>> groupedEntries =
        <DateTime, List<HistoryEntry>>{};
    for (final HistoryEntry entry in state.visibleEntries) {
      final DateTime date = entry.scheduledAt ??
          (entry.isYesterday ? today.subtract(const Duration(days: 1)) : today);
      final DateTime day = DateTime(date.year, date.month, date.day);
      groupedEntries.putIfAbsent(day, () => <HistoryEntry>[]).add(entry);
    }
    final List<DateTime> historyDays = groupedEntries.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.m,
        AppSpacing.pageInset,
        AppSpacing.l,
      ),
      children: [
        if (state.weeklyStats != null) ...[
          _WeeklySummary(l10n: l10n, stats: state.weeklyStats!),
          const SizedBox(height: AppSpacing.l),
        ],
        _HistoryFilters(state: state, model: model, l10n: l10n),
        const SizedBox(height: AppSpacing.l),
        if (state.visibleEntries.isEmpty) ...[
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(l10n.historyEmpty, style: AppTypography.body),
            ),
          ),
        ] else ...[
          for (final DateTime day in historyDays) ...[
            _HistoryGroup(
              title: _dayLabel(day, today, l10n),
              entries: groupedEntries[day]!,
              l10n: l10n,
            ),
            const SizedBox(height: AppSpacing.l),
          ],
        ],
        // Load more / end indicator
        if (state.isLoadingMore)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.m),
              child: CircularProgressIndicator(),
            ),
          )
        else if (state.hasMore && state.entries.isNotEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
              child: OutlinedButton(
                onPressed: model.loadMore,
                child: Text(l10n.historyLoadMore),
              ),
            ),
          )
        else if (!state.hasMore && state.entries.isNotEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
              child: Text(l10n.historyNoMore, style: AppTypography.body),
            ),
          ),
      ],
    );
  }

  String _dayLabel(DateTime day, DateTime today, AppLocalizations l10n) {
    if (day == today) return l10n.historyToday;
    if (day == today.subtract(const Duration(days: 1))) {
      return l10n.historyYesterday;
    }
    return DateFormat.yMMMd(l10n.localeName).format(day);
  }
}

class _WeeklySummary extends StatelessWidget {
  const _WeeklySummary({required this.l10n, required this.stats});
  final AppLocalizations l10n;
  final WeeklyStats stats;

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.primaryTint,
        borderColor: AppColors.primaryTint,
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Row(
          children: [
            Text(
              '${stats.takenPercent}%',
              style:
                  AppTypography.headingLarge.copyWith(color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.historyTakenThisWeek, style: AppTypography.title),
                  Text(
                    '${l10n.historyTakenCount} · ${l10n.historyMissedCount} · ${l10n.historySkippedCount}',
                    style: AppTypography.body,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _HistoryFilters extends StatelessWidget {
  const _HistoryFilters({
    required this.state,
    required this.model,
    required this.l10n,
  });
  final HistoryState state;
  final HistoryViewModel model;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (HistoryFilter filter, String label)
                in <(HistoryFilter, String)>[
              (HistoryFilter.sevenDays, l10n.historyFilter7Days),
              (HistoryFilter.thirtyDays, l10n.historyFilter30Days),
              (HistoryFilter.all, l10n.historyFilterAll),
              (HistoryFilter.missed, l10n.historyFilterMissed),
            ]) ...[
              AppFilterChip(
                label: label,
                selected: state.filter == filter,
                onSelected: (_) => model.setFilter(filter),
              ),
              const SizedBox(width: AppSpacing.s),
            ],
          ],
        ),
      );
}

class _HistoryGroup extends StatelessWidget {
  const _HistoryGroup({
    required this.title,
    required this.entries,
    required this.l10n,
  });
  final String title;
  final List<HistoryEntry> entries;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.title.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s),
          for (final entry in entries) ...[
            HistoryEntryTile(entry: entry, l10n: l10n),
            const SizedBox(height: AppSpacing.s),
          ],
        ],
      );
}
