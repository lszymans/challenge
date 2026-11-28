import 'package:material_ui/material_ui.dart';

import '../../resource/resources.dart';

class HoverableChip extends StatefulWidget {
  const HoverableChip({super.key, required this.child});

  final Widget child;

  @override
  State<HoverableChip> createState() => _HoverableChipState();
}

class _HoverableChipState extends State<HoverableChip> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      margin: const EdgeInsets.all(AppDimens.spaceS),
      padding: const EdgeInsets.only(
        top: AppDimens.spaceS,
        bottom: AppDimens.spaceS,
        right: AppDimens.spaceS,
        left: AppDimens.spaceM,
      ),
      decoration: ShapeDecoration(
        color: isHovered ? AppColors.neutral40 : AppColors.neutral20,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.hoverableChipRadius),
        ),
      ),
      duration: const Duration(milliseconds: 200),
      child: InkWell(
        onHover: (value) => setState(() {
          isHovered = value;
        }),
        onTap: () {}, // must be defined so that onHover works
        child: widget.child,
      ),
    );
  }
}
