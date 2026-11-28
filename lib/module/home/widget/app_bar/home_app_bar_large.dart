part of '../../home_page.dart';

class _HomeAppBarLarge extends StatelessWidget {
  const _HomeAppBarLarge();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: false,
      actions: const [
        LanguageSelector(),
        AccountMenuSelector(),
        SizedBox(width: AppDimens.spaceXL),
      ],
    );
  }
}
