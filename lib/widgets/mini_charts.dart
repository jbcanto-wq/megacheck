import 'package:material_ui/material_ui.dart';

import '../services/analytics_service.dart';
import '../services/formatters.dart';

class PrizeTrendChart extends StatelessWidget {
  const PrizeTrendChart({
    super.key,
    required this.points,
    required this.accentColor,
  });

  final List<PrizePoint> points;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const SizedBox(
        height: 110,
        child: Center(child: Text('Dados insuficientes para o gráfico.')),
      );
    }

    final maxVal = points.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final minVal = points.map((p) => p.value).reduce((a, b) => a < b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Máx.: ${formatCompactCurrency(maxVal)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
            const Spacer(),
            Text(
              'Conc. ${points.first.label} → ${points.last.label}',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            painter: _PrizeTrendPainter(
              points: points,
              minVal: minVal,
              maxVal: maxVal,
              accentColor: accentColor,
              gridColor: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrizeTrendPainter extends CustomPainter {
  _PrizeTrendPainter({
    required this.points,
    required this.minVal,
    required this.maxVal,
    required this.accentColor,
    required this.gridColor,
  });

  final List<PrizePoint> points;
  final double minVal;
  final double maxVal;
  final Color accentColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padTop = 8.0;
    const padBottom = 8.0;
    final h = size.height - padTop - padBottom;
    final w = size.width;
    final span = (maxVal - minVal).clamp(1.0, double.infinity);

    // Horizontal grid lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = padTop + (h * i / 2);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    final linePath = Path();
    final fillPath = Path();
    final offsets = <Offset>[];

    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * w;
      final norm = (points[i].value - minVal) / span;
      final y = padTop + h - (norm * h);
      final pt = Offset(x, y);
      offsets.add(pt);
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, padTop + h);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(w, padTop + h);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.30),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, padTop, w, h));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = accentColor;
    final accDotPaint = Paint()..color = const Color(0xFFF5A623);
    for (var i = 0; i < offsets.length; i++) {
      if (i == offsets.length - 1 || points[i].accumulated) {
        canvas.drawCircle(
          offsets[i],
          i == offsets.length - 1 ? 4.2 : 2.6,
          points[i].accumulated ? accDotPaint : dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PrizeTrendPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.accentColor != accentColor;
}

class VerticalBarChart extends StatelessWidget {
  const VerticalBarChart({
    super.key,
    required this.data,
    required this.barColor,
  });

  final Map<String, int> data;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final maxVal = data.values.fold<int>(1, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 128,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final entry in data.entries)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${entry.value}',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: (entry.value / maxVal).clamp(0.08, 1.0),
                          widthFactor: 0.78,
                          child: Container(
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
