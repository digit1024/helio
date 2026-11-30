import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'common.dart';

class GaugeCard extends StatelessWidget {
  final int powerW;
  final int capacityW;
  final String? updatedAt;
  const GaugeCard({
    super.key,
    required this.powerW,
    required this.capacityW,
    this.updatedAt,
  });

  @override
  Widget build(BuildContext context) {
    final pct = capacityW == 0 ? 0.0 : (powerW / capacityW).clamp(0.0, 1.0);
    return AppCard(
      child: Column(
        children: [
          SizedBox(
            height: 190,
            width: 220,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pct),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CustomPaint(
                painter: _GaugePainter(progress: v),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedCount(
                        powerW.toDouble(),
                        style: HelioText.display(
                          size: 40,
                          color: HelioColors.text,
                        ),
                      ),
                      Text(
                        'watts',
                        style: HelioText.ui(
                          size: 13,
                          color: HelioColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(v * 100).toStringAsFixed(0)}% of ${(capacityW / 1000).toStringAsFixed(0)} kW',
                        style: HelioText.ui(
                          size: 12,
                          weight: FontWeight.w600,
                          color: HelioColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (updatedAt != null)
            Text(
              'updated ${_shortTime(updatedAt!)}',
              style: HelioText.ui(size: 12, color: HelioColors.textTertiary),
            ),
        ],
      ),
    );
  }

  static String _shortTime(String iso) {
    final s = iso.replaceAll('T', ' ').substring(0, math.min(16, iso.length));
    return s;
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  _GaugePainter({required this.progress});

  static const double _start = 0.75 * math.pi; // 135deg
  static const double _sweep = 1.5 * math.pi; // 270deg

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(12, 12, size.width - 12, size.height - 12 - 14);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..color = HelioColors.surfaceMuted;
    canvas.drawArc(rect, _start, _sweep, false, track);

    if (progress > 0.001) {
      final shader = ui.Gradient.sweep(
        rect.center,
        const [HelioColors.accent, HelioColors.accentDeep, HelioColors.accent],
        [0.0, 0.6, 1.0],
        TileMode.clamp,
        _start,
        _start + _sweep,
      );
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..shader = shader;
      canvas.drawArc(rect, _start, _sweep * progress, false, p);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.progress != progress;
}
