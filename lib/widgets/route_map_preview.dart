import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Custom-painted dark vector route map rendering recorded [RoutePoint] coordinates.
class RouteMapPreview extends StatelessWidget {
  const RouteMapPreview({super.key, required this.points, this.height = 170});

  final List<RoutePoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FitnessCard(
      elevated: true,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.map_outlined,
                    size: 16,
                    color: FitAiColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text('Peta Rute GPS', style: theme.textTheme.labelLarge),
                ],
              ),
              Text(
                '${points.length} titik',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: FitAiColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: FitAiColors.background,
              borderRadius: BorderRadius.circular(FitAiRadius.md),
              border: Border.all(color: FitAiColors.border),
            ),
            child: points.length < 2
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        points.isEmpty
                            ? 'Rute akan tergambar otomatis setelah GPS merekam pergerakan.'
                            : 'Titik awal tercatat. Bergeraklah agar jalur rute terbentuk.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(FitAiRadius.md),
                    child: CustomPaint(
                      painter: _RoutePainter(points: points),
                      child: const SizedBox.expand(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({required this.points});

  final List<RoutePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw subtle grid lines.
    final gridPaint = Paint()
      ..color = FitAiColors.border.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    const steps = 4;
    for (var i = 1; i < steps; i++) {
      final dx = size.width * (i / steps);
      final dy = size.height * (i / steps);
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    const pad = 20.0;
    final drawWidth = math.max(1.0, size.width - (pad * 2));
    final drawHeight = math.max(1.0, size.height - (pad * 2));

    final spanLng = math.max(0.0001, maxLng - minLng);
    final spanLat = math.max(0.0001, maxLat - minLat);

    Offset project(RoutePoint p) {
      final nx = (p.longitude - minLng) / spanLng;
      final ny = (p.latitude - minLat) / spanLat;
      return Offset(pad + nx * drawWidth, pad + (1.0 - ny) * drawHeight);
    }

    final path = Path();
    final projected = points.map(project).toList();
    path.moveTo(projected.first.dx, projected.first.dy);
    for (var i = 1; i < projected.length; i++) {
      path.lineTo(projected[i].dx, projected[i].dy);
    }

    final glowPaint = Paint()
      ..color = FitAiColors.primary.withValues(alpha: 0.25)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final routePaint = Paint()
      ..color = FitAiColors.primary
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, routePaint);

    // Start marker (green).
    canvas.drawCircle(
      projected.first,
      5.5,
      Paint()..color = FitAiColors.success,
    );
    // End / current marker (lime with dark ring).
    canvas.drawCircle(
      projected.last,
      7.5,
      Paint()..color = FitAiColors.background,
    );
    canvas.drawCircle(
      projected.last,
      5.5,
      Paint()..color = FitAiColors.primary,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) {
    return oldDelegate.points.length != points.length ||
        (points.isNotEmpty &&
            oldDelegate.points.isNotEmpty &&
            (oldDelegate.points.last.latitude != points.last.latitude ||
                oldDelegate.points.last.longitude != points.last.longitude));
  }
}
