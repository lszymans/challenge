import 'dart:async';

import 'package:country_flags/country_flags.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../common/vm/base/base.dart';
import '../../common/widget/layout/responsive_widget_builder.dart';
import '../../data/auth/auth_repository.dart';
import '../data_import/data_import_page.dart';
import '../data_import/vm/data_import_vm.dart';
import '../review_list/review_list_page.dart';
import '../review_list/vm/review_list_vm.dart';
import '../stats/stats_page.dart';
import '../stats/vm/stats_vm.dart';
import 'vm/home_vm.dart';
import 'widget/account_menu_selector.dart';
import 'widget/language_selector.dart';
import 'widget/nav_bar/app_navigation_bar.dart';
import 'widget/nav_bar/app_navigation_rail.dart';

part 'widget/app_bar/home_app_bar_large.dart';
part 'widget/app_bar/home_app_bar_small.dart';
part 'widget/body/home_body_large.dart';
part 'widget/body/home_body_medium.dart';
part 'widget/body/home_body_small.dart';
part 'widget/body/home_tab_content.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ResponsiveWidgetBuilder(
          builder: (context, screenSize) => switch (screenSize) {
            ScreenSize.small => const _HomeAppBarSmall(),
            _ => const _HomeAppBarLarge(),
          },
        ),
      ),
      body: ResponsiveWidgetBuilder(
        builder: (context, screenSize) => SignalBuilder(
          builder: (context) {
            final currentTabIndex = context.read<HomeVm>().currentTabIndex.value;

            return switch (screenSize) {
              ScreenSize.large => _HomeBodyLarge(
                selectedTabIndex: currentTabIndex,
                onTabSelected: (tabIndex) => onTabSelected(context, tabIndex),
              ),

              ScreenSize.medium => _HomeBodyMedium(
                selectedTabIndex: currentTabIndex,
              ),

              ScreenSize.small => _HomeBodySmall(
                selectedTabIndex: currentTabIndex,
              ),
            };
          },
        ),
      ),
      bottomNavigationBar: ResponsiveWidgetBuilder(
        builder: (context, screenSize) => switch (screenSize) {
          ScreenSize.large => const SizedBox.shrink(),
          _ => SignalBuilder(
            builder: (context) {
              final currentTabIndex = context.read<HomeVm>().currentTabIndex.value;

              return AppNavigationBar(
                selectedTabIndex: currentTabIndex,
                onTabSelected: (tabIndex) => onTabSelected(context, tabIndex),
              );
            },
          ),
        },
      ),
    );
  }

  void onTabSelected(BuildContext context, int tabIndex) {
    unawaited(context.read<HomeVm>().setCurrentTabIndex(tabIndex));
  }
}
