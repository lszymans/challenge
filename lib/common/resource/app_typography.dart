import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

class AppTypography {
  AppTypography._();

  static TextStyle defaultS = GoogleFonts.lato(
    fontSize: 12,
    fontWeight: FontWeight.w300,
  );

  static TextStyle defaultMediumS = GoogleFonts.lato(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  static TextStyle defaultBoldS = GoogleFonts.lato(
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );

  static TextStyle defaultM = GoogleFonts.lato(
    fontSize: 14,
    fontWeight: FontWeight.w300,
  );

  static TextStyle defaultMediumM = GoogleFonts.lato(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static TextStyle defaultBoldM = GoogleFonts.lato(
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  static TextStyle defaultL = GoogleFonts.lato(
    fontSize: 16,
    fontWeight: FontWeight.w300,
  );

  static TextStyle defaultMediumL = GoogleFonts.lato(
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );

  static TextStyle defaultBoldL = GoogleFonts.lato(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static TextStyle h1 = GoogleFonts.lato(
    fontSize: 24,
    fontWeight: FontWeight.bold,
  );

  static TextStyle h2 = GoogleFonts.lato(
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static TextStyle errorMediumS = GoogleFonts.lato(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.error,
  );

  static TextStyle appBarTitle = GoogleFonts.lato(
    fontSize: 26,
    fontWeight: FontWeight.w700,
  );
}
