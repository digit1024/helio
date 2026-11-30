import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../state/providers.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class DayDetailScreen extends ConsumerWidget {
  final String date;
  const DayDetailScreen({super.key, required this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(dayProvider(date));
    final d = DateTime.tryParse(date);
    return Scaffold(
      appBar: AppBar(
        title: Text(d == null ? date : DateFormat('EEE d MMM yyyy').format(d)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: a.when(
                loading: () => const ShimmerBox(height: 320),
                error: (e, _) => AppCard(
                  child: ErrorView(
                    error: e,
                    onRetry: () => ref.invalidate(dayProvider(date)),
                  ),
                ),
                data: (v) {
                  final spots = v.series.isEmpty
                      ? [
                          for (var h = 0; h < 24; h++)
                            FlSpot(h.toDouble(), v.hourly[h].toDouble()),
                        ]
                      : v.series.map((p) {
                          final hm = p.t.split(':');
                          final x =
                              ((int.tryParse(hm[0]) ?? 0) +
                                      (hm.length > 1
                                          ? int.tryParse(hm[1])! / 60
                                          : 0))
                                  .toDouble();
                          return FlSpot(x, p.powerW.toDouble());
                        }).toList();
                  final maxY = spots.fold<double>(
                    0,
                    (m, s) => s.y > m ? s.y : m,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AnimatedCount(
                                    v.energyKwh,
                                    decimals: 2,
                                    style: HelioText.display(size: 34),
                                  ),
                                  Text(
                                    'kWh produced',
                                    style: HelioText.ui(
                                      size: 13,
                                      color: HelioColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _kv(
                              'Peak',
                              '${(v.peakPowerW / 1000).toStringAsFixed(1)} kW',
                            ),
                            const SizedBox(width: 18),
                            _kv(
                              'Online',
                              '${(v.onlineFraction * 100).toStringAsFixed(0)}%',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppCard(
                        child: SizedBox(
                          height: 240,
                          child: PowerAreaChart(
                            spots: spots,
                            maxY: maxY,
                            xInterval: 3,
                            bottomLabel: (x) => '${x.toInt()}h',
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _kv(String k, String v) => Column(
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    Text(v, style: HelioText.ui(size: 18, weight: FontWeight.w700)),
    Text(k, style: HelioText.ui(size: 12, color: HelioColors.textTertiary)),
  ],
);
