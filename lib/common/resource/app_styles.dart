import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_typography.dart';

class AppStyles {
  AppStyles._();

  // ElevatedButton
  static final ButtonStyle elevatedButtonL = createButtonStyleL(
    buttonColor: AppColors.orange,
    buttonColorDisabled: AppColors.neutral20,
    textColor: AppColors.neutral0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
    ),
  );

  static final ButtonStyle outlinedButtonL = createOutlinedButtonStyleL(
    buttonColor: AppColors.transparent,
    buttonColorDisabled: AppColors.neutral20,
    textColor: AppColors.orange,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
    ),
  );

  static ButtonStyle createButtonStyleL({
    required Color buttonColor,
    required Color buttonColorDisabled,
    required Color textColor,
    required OutlinedBorder shape,
    double? minWidth,
  }) {
    return ElevatedButton.styleFrom(
      textStyle: AppTypography.defaultBoldL,
      surfaceTintColor: buttonColor,
      backgroundColor: buttonColor,
      foregroundColor: textColor,
      disabledBackgroundColor: buttonColorDisabled,
      disabledForegroundColor: AppColors.neutral60,
      padding: const EdgeInsets.symmetric(
        vertical: AppDimens.buttonPaddingVertical,
        horizontal: AppDimens.buttonPaddingHorizontal,
      ),
      minimumSize: Size(minWidth ?? double.infinity, AppDimens.buttonSizeL),
      maximumSize: const Size.fromHeight(AppDimens.buttonSizeL),
      shape: shape,
    );
  }

  static ButtonStyle createOutlinedButtonStyleL({
    required Color buttonColor,
    required Color buttonColorDisabled,
    required Color textColor,
    required OutlinedBorder shape,
    double? minWidth,
  }) {
    return OutlinedButton.styleFrom(
      textStyle: AppTypography.defaultBoldL,
      surfaceTintColor: buttonColor,
      backgroundColor: buttonColor,
      foregroundColor: textColor,
      disabledBackgroundColor: buttonColorDisabled,
      disabledForegroundColor: AppColors.neutral60,
      padding: const EdgeInsets.symmetric(
        vertical: AppDimens.buttonPaddingVertical,
        horizontal: AppDimens.buttonPaddingHorizontal,
      ),
      minimumSize: Size(minWidth ?? double.infinity, AppDimens.buttonSizeL),
      maximumSize: const Size.fromHeight(AppDimens.buttonSizeL),
      shape: shape,
    );
  }
}
