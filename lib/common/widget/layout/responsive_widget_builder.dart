import 'package:material_ui/material_ui.dart';

const int minLargeScreenSize = 1024;
const int maxSmallScreenSize = 600;

enum ScreenSize {
  small,
  medium,
  large;

  static ScreenSize fromWidth(num width) {
    return switch (width) {
      >= minLargeScreenSize => ScreenSize.large,
      <= maxSmallScreenSize => ScreenSize.small,
      _ => ScreenSize.medium,
    };
  }
}

class ResponsiveWidgetBuilder extends StatelessWidget {
  const ResponsiveWidgetBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, ScreenSize screenSize) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final screenSize = ScreenSize.fromWidth(width);

        return builder(context, screenSize);
      },
    );
  }
}
