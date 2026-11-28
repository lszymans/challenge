part of '../../home_page.dart';

class _HomeBodyLarge extends StatelessWidget {
  const _HomeBodyLarge({
    required this.selectedTabIndex,
    required this.onTabSelected,
  });

  final int selectedTabIndex;
  final void Function(int)? onTabSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppNavigationRail(
          selectedTabIndex: selectedTabIndex,
          onTabSelected: onTabSelected,
        ),
        const VerticalDivider(thickness: 1, width: 1),
        Expanded(
          child: ColoredBox(
            color: AppColors.gray,
            child: Center(child: Text('$selectedTabIndex')),
          ),
        ),
      ],
    );
  }
}
