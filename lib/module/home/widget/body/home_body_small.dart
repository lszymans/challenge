part of '../../home_page.dart';

class _HomeBodySmall extends StatelessWidget {
  const _HomeBodySmall({required this.selectedTabIndex});

  final int selectedTabIndex;

  @override
  Widget build(BuildContext context) {
    return _HomeTabContent(tabIndex: selectedTabIndex);
  }
}
