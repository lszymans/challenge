part of '../../home_page.dart';

class _HomeBodySmall extends StatelessWidget {
  const _HomeBodySmall({required this.selectedTabIndex});

  final int selectedTabIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints.expand(),
      color: AppColors.black,
      child: Center(child: Text('$selectedTabIndex')),
    );
  }
}
