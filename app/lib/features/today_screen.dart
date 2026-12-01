import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../api/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/date_navigator.dart';
import '../widgets/gauge.dart';
import '../widgets/night_scene.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});
  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  DateTime _date = _today();
  HelioStatus?
  _last; // last successfully fetched status (prevents flicker to Offline)

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get _isToday {
    final n = _today();
    return _date.year == n.year && _date.month == n.month && _date.day == n.day;
  }

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_date);

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(statusProvider);
    if (status.hasValue) _last = status.value; // keep last good
    final state = _last?.state ?? 'Connecting';
    final night = state == 'Night' || state == 'Offline';
    final scrapers = ref.watch(scrapersProvider).asData?.value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isToday ? 'Today' : DateFormat('d MMM').format(_date),
                      style: HelioText.display(size: 26),
                    ),
                    StatusPill(
                      label: state,
                      color: StatusPill.colorForState(state),
                      icon: StatusPill.iconForState(state),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DateNavigator(
                    scope: DateScope.day,
                    value: _date,
                    onChanged: (d) => setState(
                      () => _date = DateTime(d.year, d.month, d.day),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_isToday) ...[
                  SkyScene(
                    night: night,
                    title: _title(state),
                    subtitle: _subtitle(state),
                  ),
                  const SizedBox(height: 14),
                  ref
                      .watch(todayProvider)
                      .when(
                        loading: () => const Column(
                          children: [
                            ShimmerBox(height: 190),
                            SizedBox(height: 14),
                            ShimmerBox(height: 90),
                          ],
                        ),
                        error: (e, _) => AppCard(
                          child: ErrorView(
                            error: e,
                            onRetry: () => ref.invalidate(todayProvider),
                          ),
                        ),
                        data: (d) => _production(d),
                      ),
                ] else
                  ref
                      .watch(dayProvider(_dateKey))
                      .when(
                        loading: () => const Column(
                          children: [
                            ShimmerBox(height: 120),
                            SizedBox(height: 14),
                            ShimmerBox(height: 180),
                          ],
                        ),
                        error: (e, _) => AppCard(
                          child: ErrorView(
                            error: e,
                            onRetry: () =>
                                ref.invalidate(dayProvider(_dateKey)),
                          ),
                        ),
                        data: (d) => _daySummary(d),
                      ),
                const SizedBox(height: 18),
                _HealthCard(
                  scraper: (scrapers != null && scrapers.isNotEmpty)
                      ? scrapers.first
                      : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _title(String s) => switch (s) {
    'Live' => 'Producing now',
    'Night' => 'Inverter asleep',
    'Degraded' => 'Scraper up, inverter unreachable',
    'Connecting' => 'Connecting…',
    _ => 'Scraper offline',
  };
  String _subtitle(String s) => switch (s) {
    'Live' => 'Helio is reading your inverter',
    'Night' => 'No sunlight — resumes at sunrise',
    'Degraded' => 'AP reachable but no data',
    'Connecting' => 'Reaching the Helio server',
    _ => 'No heartbeat from the ESP',
  };

  Widget _production(TodayOverview d) {
    final spots = [
      for (var h = 0; h < 24; h++) FlSpot(h.toDouble(), d.hourly[h].toDouble()),
    ];
    final maxY = d.hourly.reduce((a, b) => a > b ? a : b).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GaugeCard(
          powerW: d.powerW,
          capacityW: d.capacityW,
          updatedAt: d.updatedAt,
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Energy today',
                style: HelioText.ui(size: 13, color: HelioColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AnimatedCount(
                    d.energyTodayKwh,
                    decimals: 2,
                    style: HelioText.display(size: 40),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 6, bottom: 8),
                    child: Text(
                      'kWh',
                      style: HelioText.ui(
                        size: 16,
                        weight: FontWeight.w600,
                        color: HelioColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    'vs ${d.yesterdayKwh.toStringAsFixed(1)} yesterday',
                    style: HelioText.ui(
                      size: 13,
                      color: HelioColors.textTertiary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  DeltaChip(d.energyTodayKwh - d.yesterdayKwh),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle(
          'Power today',
          trailing: Text(
            '${(maxY / 1000).toStringAsFixed(1)} kW peak',
            style: HelioText.ui(size: 12, color: HelioColors.textTertiary),
          ),
        ),
        AppCard(
          child: SizedBox(
            height: 180,
            child: PowerAreaChart(
              spots: spots,
              maxY: maxY,
              xInterval: 4,
              bottomLabel: (x) => '${x.toInt()}h',
            ),
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle('Details'),
        AppCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatTile(
                icon: Icons.bolt,
                color: HelioColors.accent,
                value: '${(d.peakPowerW / 1000).toStringAsFixed(1)} kW',
                label: 'Peak power',
              ),
              StatTile(
                icon: Icons.timer_outlined,
                color: HelioColors.info,
                value: '${d.uptimePct}%',
                label: 'Uptime',
              ),
              StatTile(
                icon: Icons.eco,
                color: HelioColors.positive,
                value:
                    '${NumberFormat.decimalPattern().format(d.impact.co2Kg.round())} kg',
                label: 'CO₂ saved',
              ),
              StatTile(
                icon: Icons.electric_car,
                color: HelioColors.textSecondary,
                value: '${d.impact.kmEv.round()} km',
                label: 'EV driven',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _daySummary(DayData d) {
    final spots = d.hourly
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.toDouble()))
        .toList();
    final maxY = d.hourly.isEmpty
        ? 0.0
        : d.hourly.reduce((a, b) => a > b ? a : b).toDouble();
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
                    Text(
                      'Energy',
                      style: HelioText.ui(
                        size: 13,
                        color: HelioColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AnimatedCount(
                          d.energyKwh,
                          decimals: 2,
                          style: HelioText.display(size: 40),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 6, bottom: 8),
                          child: Text(
                            'kWh',
                            style: HelioText.ui(
                              size: 16,
                              weight: FontWeight.w600,
                              color: HelioColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _kv('Peak', '${(d.peakPowerW / 1000).toStringAsFixed(1)} kW'),
              const SizedBox(width: 18),
              _kv('Online', '${(d.onlineFraction * 100).toStringAsFixed(0)}%'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionTitle('Power curve'),
        AppCard(
          child: SizedBox(
            height: 200,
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
  }

  Widget _kv(String k, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(v, style: HelioText.ui(size: 18, weight: FontWeight.w700)),
      Text(k, style: HelioText.ui(size: 12, color: HelioColors.textTertiary)),
    ],
  );
}

class _HealthCard extends StatelessWidget {
  final Scraper? scraper;
  const _HealthCard({required this.scraper});

  @override
  Widget build(BuildContext context) {
    final s = scraper;
    final alive = s?.online ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Scraper · ESPscrapper',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: alive ? HelioColors.positive : HelioColors.danger,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                alive ? 'alive' : 'down',
                style: HelioText.ui(size: 12, color: HelioColors.textSecondary),
              ),
            ],
          ),
        ),
        AppCard(
          child: s == null
              ? Text(
                  'No heartbeat yet.',
                  style: HelioText.ui(
                    size: 13,
                    color: HelioColors.textSecondary,
                  ),
                )
              : Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _kv('Signal', s.rssi == null ? '—' : '${s.rssi} dBm'),
                        _kv(
                          'Free heap',
                          s.freeHeap == null
                              ? '—'
                              : '${(s.freeHeap! / 1024).toStringAsFixed(0)} KB',
                        ),
                        _kv('Uptime', s.uptime),
                        _kv('Restarts', '${s.restarts ?? 0}'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          Icons.wifi_tethering,
                          size: 16,
                          color: HelioColors.textTertiary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Last heartbeat: ${_ago(s.secondsSinceHeartbeat)}  ·  reason: ${s.reason ?? "reading"}  ·  reboot: ${s.cause ?? "—"}',
                            style: HelioText.ui(
                              size: 12,
                              color: HelioColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  static String _ago(int? secs) {
    if (secs == null) return 'never';
    if (secs < 60) return '${secs}s ago';
    if (secs < 3600) return '${(secs / 60).floor()}m ago';
    return '${(secs / 3600).floor()}h ago';
  }

  Widget _kv(String k, String v) => Column(
    children: [
      Text(v, style: HelioText.ui(size: 16, weight: FontWeight.w700)),
      const SizedBox(height: 2),
      Text(k, style: HelioText.ui(size: 11, color: HelioColors.textTertiary)),
    ],
  );
}
