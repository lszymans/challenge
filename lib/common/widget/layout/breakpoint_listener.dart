import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'responsive_widget_builder.dart';

/// Closes overlays (PopupMenuButton, BottomSheet, etc.) when screen size
/// crosses breakpoint between small and medium ScreenSize.
/// Recommended to be used only once on GetMaterialApp for the entire app.
class BreakpointListener extends StatefulWidget {
  const BreakpointListener({super.key, required this.child});

  final Widget child;

  @override
  State<BreakpointListener> createState() => _BreakpointListenerState();
}

class _BreakpointListenerState extends State<BreakpointListener> {
  bool _wasSmall = false;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final screenSize = ScreenSize.fromWidth(width);
    final isSmall = screenSize == ScreenSize.small;

    if (_wasSmall != isSmall) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.pop();
      });
    }

    _wasSmall = screenSize == ScreenSize.small;
    return widget.child;
  }
}
