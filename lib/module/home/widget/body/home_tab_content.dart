part of '../../home_page.dart';

class _HomeTabContent extends StatelessWidget {
  const _HomeTabContent({required this.tabIndex});

  final int tabIndex;

  @override
  Widget build(BuildContext context) {
    return switch (tabIndex) {
      HomeVm.dataImportTab => const VmProvider<DataImportVm>(child: DataImportPage()),
      HomeVm.statsTab => const VmProvider<StatsVm>(child: StatsPage()),
      _ => const VmProvider<ReviewListVm>(child: ReviewListPage()),
    };
  }
}
