part of '../../home_page.dart';

class _HomeBodyMedium extends StatelessWidget {
  const _HomeBodyMedium({required this.selectedTabIndex});

  final int selectedTabIndex;

  @override
  Widget build(BuildContext context) {
    return _HomeTabContent(tabIndex: selectedTabIndex);
  }
}
