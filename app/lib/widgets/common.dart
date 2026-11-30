import 'package:flutter/material.dart';

import '../theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HelioColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: HelioText.ui(
              size: 12,
              weight: FontWeight.w700,
              color: HelioColors.textTertiary,
              letterSpacing: 1.0,
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class AnimatedCount extends StatefulWidget {
  final double value;
  final int decimals;
  final String suffix;
  final TextStyle style;
  const AnimatedCount(
    this.value, {
    super.key,
    this.decimals = 0,
    this.suffix = '',
    required this.style,
  });
  @override
  State<AnimatedCount> createState() => _AnimatedCountState();
}

class _AnimatedCountState extends State<AnimatedCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late Animation<double> _a = Tween(
    begin: 0.0,
    end: widget.value,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(AnimatedCount old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _a = Tween(begin: old.value, end: widget.value).animate(
        CurvedAnimation(parent: _c..reset(), curve: Curves.easeOutCubic),
      );
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Text(
        _a.value.toStringAsFixed(widget.decimals) + widget.suffix,
        style: widget.style,
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const StatTile({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value, style: HelioText.ui(size: 17, weight: FontWeight.w700)),
        Text(
          label,
          style: HelioText.ui(size: 12, color: HelioColors.textSecondary),
        ),
      ],
    );
  }
}

class DeltaChip extends StatelessWidget {
  final double delta;
  const DeltaChip(this.delta, {super.key});
  @override
  Widget build(BuildContext context) {
    final up = delta >= 0;
    final color = up ? HelioColors.positive : HelioColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.arrow_upward : Icons.arrow_downward,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            '${up ? '+' : ''}${delta.toStringAsFixed(1)}',
            style: HelioText.ui(
              size: 12,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatefulWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  static Color colorForState(String state) => switch (state) {
    'Live' => HelioColors.positive,
    'Night' => HelioColors.info,
    'Degraded' => HelioColors.warn,
    _ => HelioColors.danger,
  };

  static IconData iconForState(String state) => switch (state) {
    'Live' => Icons.wb_sunny_rounded,
    'Night' => Icons.nightlight_round,
    'Degraded' => Icons.warning_amber_rounded,
    _ => Icons.cloud_off_rounded,
  };

  @override
  State<StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends State<StatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLive = widget.label == 'Live';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.color,
                boxShadow: isLive
                    ? [
                        BoxShadow(
                          color: widget.color.withValues(
                            alpha: 0.6 * _c.value + 0.2,
                          ),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 7),
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 15, color: widget.color),
            const SizedBox(width: 5),
          ],
          Text(
            widget.label,
            style: HelioText.ui(
              size: 13,
              weight: FontWeight.w600,
              color: widget.color,
            ),
          ),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  const ErrorView({super.key, required this.error, this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 42, color: HelioColors.danger),
          const SizedBox(height: 12),
          Text(
            'Cannot reach Helio server',
            style: HelioText.ui(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: HelioText.ui(size: 13, color: HelioColors.textSecondary),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}

class ShimmerBox extends StatefulWidget {
  final double width, height;
  final BorderRadius? radius;
  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    this.height = 100,
    this.radius,
  });
  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = _c.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.radius ?? BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * v, -0.3),
              end: Alignment(0.2 + 2 * v, 0.3),
              colors: [
                HelioColors.surfaceMuted,
                HelioColors.border,
                HelioColors.surfaceMuted,
              ],
            ),
          ),
        );
      },
    );
  }
}
