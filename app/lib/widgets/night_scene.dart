import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// A slim day/night sky banner. `night` true -> moon + stars + indigo;
/// false -> sun + warm gradient. Cross-fades when the state changes.
class SkyScene extends StatelessWidget {
  final bool night;
  final String title;
  final String subtitle;
  const SkyScene({
    super.key,
    required this.night,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: Container(
        key: ValueKey(night),
        height: 132,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _SkyPainter(night: night)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: HelioText.ui(
                      size: 18,
                      weight: FontWeight.w700,
                      color: night ? Colors.white : HelioColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: HelioText.ui(
                      size: 13,
                      color: night ? Colors.white70 : HelioColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final bool night;
  _SkyPainter({required this.night});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final sky = night
        ? const [Color(0xFF16224E), Color(0xFF0A0E1C)]
        : const [Color(0xFFFFF0D2), Color(0xFFFFD9A0)];
    canvas.drawRect(
      rect,
      Paint()..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, sky),
    );

    final cx = size.width - 96, cy = 52.0;
    if (night) {
      // stars
      final rnd = math.Random(7);
      final p = Paint()..color = Colors.white;
      for (var i = 0; i < 26; i++) {
        final x = rnd.nextDouble() * size.width * 0.7;
        final y = rnd.nextDouble() * size.height * 0.7;
        canvas.drawCircle(
          Offset(x, y),
          rnd.nextDouble() * 1.4 + 0.4,
          p
            ..color = Colors.white.withValues(
              alpha: 0.3 + rnd.nextDouble() * 0.6,
            ),
        );
      }
      // crescent moon
      final moon = Paint()..color = const Color(0xFFF4F1E6);
      canvas.drawCircle(Offset(cx, cy), 30, moon);
      canvas.drawCircle(
        Offset(cx + 12, cy - 6),
        26,
        Paint()
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, sky),
      );
    } else {
      // sun glow + disc + rays
      final glow = Paint()
        ..shader = ui.Gradient.radial(Offset(cx, cy), 70, [
          HelioColors.accent.withValues(alpha: 0.45),
          HelioColors.accent.withValues(alpha: 0.0),
        ]);
      canvas.drawCircle(Offset(cx, cy), 70, glow);
      canvas.drawCircle(
        Offset(cx, cy),
        30,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx - 30, cy - 30),
            Offset(cx + 30, cy + 30),
            const [Color(0xFFFFD267), Color(0xFFFF7A00)],
          ),
      );
      final ray = Paint()
        ..color = HelioColors.accent
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        canvas.drawLine(
          Offset(cx + math.cos(a) * 40, cy + math.sin(a) * 40),
          Offset(cx + math.cos(a) * 52, cy + math.sin(a) * 52),
          ray,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.night != night;
}
