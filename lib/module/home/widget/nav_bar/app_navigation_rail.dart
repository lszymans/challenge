import 'package:material_ui/material_ui.dart';

import '../../../../common/resource/resources.dart';

class AppNavigationRail extends StatelessWidget {
  const AppNavigationRail({
    super.key,
    required this.selectedTabIndex,
    this.onTabSelected,
  });

  final int selectedTabIndex;
  final void Function(int)? onTabSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      selectedIndex: selectedTabIndex,
      onDestinationSelected: onTabSelected,
      extended: true,
      destinations: [
        NavigationRailDestination(
          icon: const Icon(Icons.home),
          label: Text(context.tr(LocaleKeys.menuHome)),
        ),
        NavigationRailDestination(
          icon: const Icon(Icons.people),
          label: Text(context.tr(LocaleKeys.menuTeam)),
        ),
      ],
    );
  }
}
