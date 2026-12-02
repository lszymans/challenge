import 'package:material_ui/material_ui.dart';

import '../../../../common/resource/resources.dart';

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.selectedTabIndex,
    this.onTabSelected,
  });

  final int selectedTabIndex;
  final void Function(int)? onTabSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedTabIndex,
      onDestinationSelected: onTabSelected,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.fact_check, color: AppColors.gray),
          selectedIcon: const Icon(Icons.fact_check, color: AppColors.white),
          label: context.tr(LocaleKeys.menuReviews),
        ),
        NavigationDestination(
          icon: const Icon(Icons.upload_file, color: AppColors.gray),
          selectedIcon: const Icon(Icons.upload_file, color: AppColors.white),
          label: context.tr(LocaleKeys.menuDataImport),
        ),
        NavigationDestination(
          icon: const Icon(Icons.bar_chart, color: AppColors.gray),
          selectedIcon: const Icon(Icons.bar_chart, color: AppColors.white),
          label: context.tr(LocaleKeys.menuStats),
        ),
      ],
    );
  }
}
