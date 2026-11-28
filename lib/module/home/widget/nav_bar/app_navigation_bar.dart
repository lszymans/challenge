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
          icon: const Icon(Icons.home, color: AppColors.gray),
          selectedIcon: const Icon(Icons.home, color: AppColors.white),
          label: context.tr(LocaleKeys.menuHome),
        ),
        NavigationDestination(
          icon: const Icon(Icons.people, color: AppColors.gray),
          selectedIcon: const Icon(Icons.people, color: AppColors.white),
          label: context.tr(LocaleKeys.menuTeam),
        ),
      ],
    );
  }
}
