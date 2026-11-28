import 'package:easy_debounce/easy_throttle.dart';
import 'package:material_ui/material_ui.dart';

import '../../resource/resources.dart';

enum AppSnackBarStatus {
  success(
    iconPath: Icons.check_circle_outlined,
    iconColor: AppColors.success,
    backgroundColor: AppColors.success2,
    textColor: AppColors.success,
  ),
  info(
    iconPath: Icons.info_outline,
    iconColor: AppColors.info,
    backgroundColor: AppColors.info2,
    textColor: AppColors.info,
  ),
  error(
    iconPath: Icons.error_outline,
    iconColor: AppColors.error,
    backgroundColor: AppColors.error2,
    textColor: AppColors.error,
  );

  const AppSnackBarStatus({
    required this.iconPath,
    required this.iconColor,
    required this.backgroundColor,
    required this.textColor,
  });

  final IconData iconPath;
  final Color iconColor;
  final Color backgroundColor;
  final Color textColor;
}

class AppSnackBarParams {
  AppSnackBarParams({required this.status, this.header, required this.body});

  final AppSnackBarStatus status;
  final String? header;
  final String body;
}

class AppMessage extends StatelessWidget {
  const AppMessage({super.key, required this.params});

  final AppSnackBarParams params;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: params.status.backgroundColor,
        borderRadius: BorderRadius.circular(AppDimens.appMessageRadius),
      ),
      padding: const EdgeInsets.all(AppDimens.appMessagePadding),
      child: Row(
        children: [
          Container(
            width: AppDimens.appMessageIconSize,
            height: AppDimens.appMessageIconSize,
            decoration: const ShapeDecoration(
              color: AppColors.neutral0,
              shape: CircleBorder(),
            ),
            child: Icon(params.status.iconPath, color: params.status.iconColor),
          ),
          const SizedBox(width: 2 * AppDimens.spaceS),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (params.header != null)
                  Flexible(
                    child: Text(
                      params.header!,
                      style: AppTypography.defaultBoldL.copyWith(
                        color: params.status.textColor,
                      ),
                    ),
                  ),
                Flexible(
                  child: Text(
                    params.body,
                    style: AppTypography.defaultBoldS.copyWith(
                      color: params.status.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppSnackBar {
  static void show({
    required BuildContext context,
    required String tag,
    required AppSnackBarParams params,
    Duration duration = const Duration(milliseconds: 4000),
  }) {
    EasyThrottle.throttle(tag, duration, () {
      final overlay = Overlay.of(context);

      final entry = OverlayEntry(
        builder: (context) {
          return Positioned(
            bottom: AppDimens.sideSpace,
            right: AppDimens.sideSpace,
            left: AppDimens.sideSpace,
            child: Center(
              child: Material(
                elevation: AppDimens.snackBarElevation,
                color: AppColors.transparent,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppDimens.snackBarMaxWidth,
                  ),
                  child: AppMessage(params: params),
                ),
              ),
            ),
          );
        },
      );

      overlay.insert(entry);

      Future.delayed(duration, entry.remove);
    });
  }
}
