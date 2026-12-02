import 'package:material_ui/material_ui.dart';

import '../../../common/resource/resources.dart';
import '../../../data/review/entity/review_pack.dart';

/// Monthly seat utilisation as a small line chart (0-100%).
class UtilisationChart extends StatelessWidget {
  const UtilisationChart({super.key, required this.points});

  final List<UsagePoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const SizedBox.shrink();
    final labelStyle = Theme.of(context).textTheme.bodySmall;
    final month = DateFormat.yMMM(context.locale.toString());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr(LocaleKeys.reviewUsageChart), style: labelStyle),
        const SizedBox(height: AppDimens.spaceXS),
        SizedBox(
          height: 80,
          width: double.infinity,
          child: CustomPaint(
            painter: _LinePainter(
              values: [for (final p in points) p.utilisation.clamp(0, 1).toDouble()],
              color: AppColors.orange,
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(month.format(points.first.month), style: labelStyle),
            Text(
              '${(points.last.utilisation * 100).round()}%',
              style: labelStyle,
            ),
            Text(month.format(points.last.month), style: labelStyle),
          ],
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (final level in const [0.0, 0.5, 1.0]) {
      final y = size.height * (1 - level);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final step = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final point = Offset(i * step, size.height * (1 - values[i]));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
