import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/widget/snack_bar/hoverable_chip.dart';

class AccountMenuSelector extends StatelessWidget {
  const AccountMenuSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final textStyle = AppTypography.defaultBoldM.copyWith(
      color: AppColors.black,
    );
    return HoverableChip(
      child: PopupMenuButton<void>(
        tooltip: '',
        color: AppColors.neutral20,
        itemBuilder: (context) => [
          PopupMenuItem<Widget>(
            child: ListTile(
              leading: const Icon(Icons.settings, color: AppColors.gray),
              title: Text(context.tr(LocaleKeys.settings), style: textStyle),
              onTap: () {
                context.pop();
              },
            ),
          ),
          PopupMenuItem<Widget>(
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.gray),
              title: Text(context.tr(LocaleKeys.aboutApp), style: textStyle),
              onTap: () {
                context.pop();
              },
            ),
          ),
        ],
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: FittedBox(
                child: Icon(Icons.person, color: AppColors.gray),
              ),
            ),
            SizedBox(width: AppDimens.spaceXS),
            Icon(Icons.keyboard_arrow_down),
          ],
        ),
      ),
    );
  }
}
