import 'dart:async';

import 'package:country_flags/country_flags.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../common/widget/snack_bar/hoverable_chip.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return HoverableChip(
      child: PopupMenuButton<void>(
        tooltip: context.tr(LocaleKeys.selectLanguage),
        color: AppColors.neutral20,
        itemBuilder: (context) {
          return context.supportedLocales
              .map(
                (locale) => PopupMenuItem<void>(
                  child: ListTile(
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimens.spaceS,
                        horizontal: AppDimens.spaceM,
                      ),
                      child: FittedBox(
                        child: CountryFlag.fromLanguageCode(
                          locale.languageCode,
                        ),
                      ),
                    ),
                    title: Text(
                      locale.nativeName,
                      style: AppTypography.defaultBoldM.copyWith(
                        color: AppColors.black,
                      ),
                    ),
                    onTap: () {
                      unawaited(context.setLocale(locale));
                      context.pop();
                    },
                  ),
                ),
              )
              .toList();
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              child: CountryFlag.fromLanguageCode(context.locale.languageCode),
            ),
            const SizedBox(width: AppDimens.spaceXS),
            const Icon(Icons.keyboard_arrow_down),
          ],
        ),
      ),
    );
  }
}
