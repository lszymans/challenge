import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'resources.dart';

class AppThemes {
  AppThemes._();

  static final ThemeData appBaseTheme = ThemeData(
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.neutral0,
      secondary: AppColors.secondary,
      onSecondary: AppColors.neutral0,
      error: AppColors.error,
      onError: AppColors.neutral0,
      surface: AppColors.neutral100,
      onSurface: AppColors.neutral60,
    ),
    scaffoldBackgroundColor: AppColors.white,
    textTheme: GoogleFonts.latoTextTheme(ThemeData.light().textTheme),
    appBarTheme: AppBarTheme(
      surfaceTintColor: AppColors.primary,
      backgroundColor: AppColors.primary,
      titleTextStyle: AppTypography.h1.copyWith(color: AppColors.white),
      centerTitle: false,
      elevation: 0,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );

  static final ThemeData appDarkTheme = ThemeData(
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.black,
      onPrimary: AppColors.orange,
      secondary: AppColors.secondary,
      onSecondary: AppColors.neutral0,
      error: AppColors.error,
      onError: AppColors.neutral0,
      surface: AppColors.neutral100,
      onSurface: AppColors.neutral60,
    ),
    scaffoldBackgroundColor: AppColors.black,
    textTheme: GoogleFonts.latoTextTheme(ThemeData.dark().textTheme),
    appBarTheme: AppBarTheme(
      surfaceTintColor: AppColors.black,
      backgroundColor: AppColors.black,
      titleTextStyle: AppTypography.h1.copyWith(color: AppColors.white),
      centerTitle: false,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateTextStyle.resolveWith(
        (Set<WidgetState> states) => AppTypography.defaultBoldL.copyWith(
          color: states.contains(WidgetState.selected) ? AppColors.orange : AppColors.gray,
        ),
      ),
      indicatorColor: AppColors.orange,
      backgroundColor: AppColors.black,
    ),
    navigationRailTheme: NavigationRailThemeData(
      indicatorColor: AppColors.orange,
      backgroundColor: AppColors.black,
      selectedLabelTextStyle: AppTypography.defaultBoldL.copyWith(
        color: AppColors.orange,
      ),
      unselectedLabelTextStyle: AppTypography.defaultBoldL.copyWith(
        color: AppColors.gray,
      ),
      selectedIconTheme: const IconThemeData(color: AppColors.white),
      unselectedIconTheme: const IconThemeData(color: AppColors.gray),
    ),
    inputDecorationTheme: InputDecorationTheme(
      errorStyle: AppTypography.errorMediumS,
      helperStyle: AppTypography.errorMediumS,
      hintStyle: AppTypography.defaultM.copyWith(color: AppColors.neutral60),
      suffixStyle: AppTypography.defaultM.copyWith(color: AppColors.neutral40),
      filled: true,
      fillColor: AppColors.neutral0,
      contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
        borderSide: const BorderSide(
          color: AppColors.neutral20,
          width: AppDimens.textFieldBorderWidth,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
        borderSide: const BorderSide(
          color: AppColors.neutral20,
          width: AppDimens.textFieldBorderWidth,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
        borderSide: const BorderSide(
          color: AppColors.orange,
          width: AppDimens.textFieldBorderWidth,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: AppDimens.textFieldBorderWidth,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.textFieldRadius),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: AppDimens.textFieldBorderWidth,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: AppStyles.elevatedButtonL,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: AppStyles.outlinedButtonL,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
