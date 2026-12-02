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
          icon: const Icon(Icons.fact_check),
          label: Text(context.tr(LocaleKeys.menuReviews)),
        ),
        NavigationRailDestination(
          icon: const Icon(Icons.upload_file),
          label: Text(context.tr(LocaleKeys.menuDataImport)),
        ),
        NavigationRailDestination(
          icon: const Icon(Icons.bar_chart),
          label: Text(context.tr(LocaleKeys.menuStats)),
        ),
      ],
    );
  }
}
