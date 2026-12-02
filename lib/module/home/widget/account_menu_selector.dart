import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/widget/snack_bar/hoverable_chip.dart';
import '../../../data/auth/auth_repository.dart';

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
            enabled: false,
            child: ListTile(
              title: Text(GetIt.I<IAuthRepository>().currentUser?.fullName ?? '', style: textStyle),
              subtitle: Text(
                GetIt.I<IAuthRepository>().currentUser?.email ?? '',
                style: const TextStyle(color: AppColors.gray),
              ),
            ),
          ),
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
          PopupMenuItem<Widget>(
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.gray),
              title: Text(context.tr(LocaleKeys.signOut), style: textStyle),
              onTap: () {
                context.pop();
                unawaited(GetIt.I<IAuthRepository>().signOut());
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
