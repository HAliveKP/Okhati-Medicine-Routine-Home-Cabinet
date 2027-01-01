import 'package:material_ui/material_ui.dart';

import '../constants/sizes.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Four tabs in a rounded navigation bar.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTabTapped,
  });

  final int currentIndex;
  final ValueChanged<int> onTabTapped;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final tabs = [
      (icon: Icons.calendar_today_outlined, label: l10n.navToday),
      (icon: Icons.medication_outlined, label: l10n.navCabinet),
      (icon: Icons.people_outline, label: l10n.navFamily),
      (icon: Icons.menu, label: l10n.navMore),
    ];
    final int selected = currentIndex.clamp(0, tabs.length - 1);
    return SafeArea(
      top: false,
      child: SizedBox(
        height: AppSizes.bottomNavHeight,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: AppColors.textPrimary,
            borderRadius: BorderRadius.all(Radius.circular(40)),
          ),
          child: Row(
            children: List.generate(tabs.length, (int index) {
              final tab = tabs[index];
              final bool active = index == selected;
              final Color color =
                  active ? AppColors.textPrimary : AppColors.line;
              return Expanded(
                child: Semantics(
                  selected: active,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(32),
                    onTap: () => onTabTapped(index),
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        color: active ? AppColors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(tab.icon, size: 24, color: color),
                          const SizedBox(height: 4),
                          Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (active
                                    ? AppTypography.navLabelActive
                                    : AppTypography.navLabel)
                                .copyWith(color: color),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
