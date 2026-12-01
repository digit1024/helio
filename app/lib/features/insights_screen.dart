import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../state/providers.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/date_navigator.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});
  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _seg = 1; // Month
  final DateTime _now = DateTime.now();
  late DateTime _day = DateTime(_now.year, _now.month, _now.day);
  late DateTime _month = DateTime(_now.year, _now.month, 1);
  late int _year = _now.year;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Insights', style: HelioText.display(size: 26)),
                const SizedBox(height: 14),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Day')),
                    ButtonSegment(value: 1, label: Text('Month')),
                    ButtonSegment(value: 2, label: Text('Year')),
                    ButtonSegment(value: 3, label: Text('All')),
                  ],
                  selected: {_seg},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _seg = s.first),
                ),
                const SizedBox(height: 14),
                if (_seg != 3)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: switch (_seg) {
                      0 => DateNavigator(
                        scope: DateScope.day,
                        value: _day,
                        onChanged: (d) => setState(
                          () => _day = DateTime(d.year, d.month, d.day),
                        ),
                      ),
                      2 => DateNavigator(
                        scope: DateScope.year,
                        value: DateTime(_year, 1, 1),
                        onChanged: (d) => setState(() => _year = d.year),
                      ),
                      _ => DateNavigator(
                        scope: DateScope.month,
                        value: _month,
                        onChanged: (d) => setState(
                          () => _month = DateTime(d.year, d.month, 1),
                        ),
                      ),
                    },
                  ),
                const SizedBox(height: 16),
                switch (_seg) {
                  0 => _DayBody(date: DateFormat('yyyy-MM-dd').format(_day)),
                  2 => _YearBody(year: _year),
                  3 => const _AllBody(),
                  _ => _MonthBody(month: DateFormat('yyyy-MM').format(_month)),
                },
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayBody extends ConsumerWidget {
  final String date;
  const _DayBody({required this.date});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(dayProvider(date));
    return a.when(
      loading: () => const ShimmerBox(height: 320),
      error: (e, _) => AppCard(
        child: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(dayProvider(date)),
        ),
      ),
      data: (d) {
        final spots = d.series.isEmpty
            ? [
                for (var h = 0; h < 24; h++)
                  FlSpot(h.toDouble(), d.hourly[h].toDouble()),
              ]
            : d.series.map((p) {
                final hm = p.t.split(':');
                return FlSpot(
                  ((int.tryParse(hm[0]) ?? 0) + (int.tryParse(hm[1])! / 60))
                      .toDouble(),
                  p.powerW.toDouble(),
                );
              }).toList();
        final maxY = spots.fold<double>(0, (m, s) => s.y > m ? s.y : m);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(
              big: '${d.energyKwh.toStringAsFixed(2)} kWh',
              sub: date,
              right: [
                _kv('Peak', '${(d.peakPowerW / 1000).toStringAsFixed(1)} kW'),
                _kv(
                  'Online',
                  '${(d.onlineFraction * 100).toStringAsFixed(0)}%',
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              child: SizedBox(
                height: 220,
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
    );
  }
}

class _MonthBody extends ConsumerWidget {
  final String month;
  const _MonthBody({required this.month});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(monthProvider(month));
    return a.when(
      loading: () => const ShimmerBox(height: 320),
      error: (e, _) => AppCard(
        child: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(monthProvider(month)),
        ),
      ),
      data: (d) {
        final bars = [
          for (final day in d.days)
            BarEntry(
              day.date.substring(8),
              day.energyKwh,
              highlight: day.date == d.bestDate,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(
              big: '${d.energyKwh.toStringAsFixed(1)} kWh',
              sub: _monthLabel(month),
              right: [
                _kv('Daily avg', d.avgDailyKwh.toStringAsFixed(1)),
                _kv('Best', d.bestKwh.toStringAsFixed(1)),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(child: _bars(bars)),
            if (d.prevMonthKwh > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Last month ${d.prevMonthKwh.toStringAsFixed(1)} kWh',
                  textAlign: TextAlign.center,
                  style: HelioText.ui(
                    size: 12,
                    color: HelioColors.textTertiary,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _YearBody extends ConsumerWidget {
  final int year;
  const _YearBody({required this.year});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(yearProvider(year));
    const mn = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    return a.when(
      loading: () => const ShimmerBox(height: 320),
      error: (e, _) => AppCard(
        child: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(yearProvider(year)),
        ),
      ),
      data: (d) {
        final bars = [
          for (final m in d.months)
            BarEntry(
              mn[int.parse(m.month.substring(5)) - 1],
              m.energyKwh,
              highlight: m.month == d.bestMonth,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(
              big:
                  '${NumberFormat.decimalPattern().format(d.energyKwh.round())} kWh',
              sub: '$year',
              right: [
                _kv(
                  'Prev year',
                  NumberFormat.decimalPattern().format(d.prevYearKwh.round()),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(child: _bars(bars)),
          ],
        );
      },
    );
  }
}

class _AllBody extends ConsumerWidget {
  const _AllBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(summaryProvider);
    return a.when(
      loading: () => const ShimmerBox(height: 320),
      error: (e, _) => AppCard(
        child: ErrorView(
          error: e,
          onRetry: () => ref.invalidate(summaryProvider),
        ),
      ),
      data: (s) {
        final bars = [
          for (final y in s.byYear) BarEntry('${y.year}', y.energyKwh),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(
              big:
                  '${NumberFormat.decimalPattern().format(s.lifetimeKwh.round())} kWh',
              sub: 'lifetime',
              right: [
                _kv('Best day', s.bestDate ?? '—'),
                _kv('Streak', '${s.currentStreak}d'),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatTile(
                    icon: Icons.eco,
                    color: HelioColors.positive,
                    value:
                        '${NumberFormat.decimalPattern().format(s.impact.co2Kg.round())} kg',
                    label: 'CO₂ avoided',
                  ),
                  StatTile(
                    icon: Icons.event_available,
                    color: HelioColors.info,
                    value: '${s.totalDays}',
                    label: 'days logged',
                  ),
                  StatTile(
                    icon: Icons.bar_chart,
                    color: HelioColors.accent,
                    value: '${s.longestStreak}d',
                    label: 'best streak',
                  ),
                  StatTile(
                    icon: Icons.emoji_events,
                    color: HelioColors.accent,
                    value: s.bestKwh.toStringAsFixed(1),
                    label: 'best kWh',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionTitle('By year'),
            AppCard(child: _bars(bars)),
          ],
        );
      },
    );
  }
}

Widget _bars(List<BarEntry> bars) => SizedBox(
  height: 220,
  child: bars.isEmpty ? _noData() : EnergyBars(bars: bars),
);
Widget _noData() => Center(
  child: Text(
    'No data yet',
    style: HelioText.ui(size: 13, color: HelioColors.textTertiary),
  ),
);

class _Head extends StatelessWidget {
  final String big;
  final String sub;
  final List<Widget> right;
  const _Head({required this.big, required this.sub, this.right = const []});
  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(big, style: HelioText.display(size: 32)),
                Text(
                  sub,
                  style: HelioText.ui(
                    size: 13,
                    color: HelioColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          for (final r in right)
            Padding(padding: const EdgeInsets.only(left: 18), child: r),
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

String _monthLabel(String ym) {
  final parts = ym.split('-');
  if (parts.length != 2) return ym;
  const names = [
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final m = int.tryParse(parts[1]);
  return m == null ? ym : '${names[m]} ${parts[0]}';
}
