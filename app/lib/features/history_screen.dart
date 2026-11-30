import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today =
        ref.watch(statusProvider).asData?.value.date ??
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    final ym = today.substring(0, 7);
    final a = ref.watch(monthProvider(ym));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('History', style: HelioText.display(size: 26)),
                const SizedBox(height: 4),
                Text(
                  _monthLabel(ym),
                  style: HelioText.ui(
                    size: 14,
                    color: HelioColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                a.when(
                  loading: () => Column(
                    children: List.generate(
                      6,
                      (_) => const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: ShimmerBox(height: 66),
                      ),
                    ),
                  ),
                  error: (e, _) => AppCard(
                    child: ErrorView(
                      error: e,
                      onRetry: () => ref.invalidate(monthProvider(ym)),
                    ),
                  ),
                  data: (d) {
                    final days = d.days.reversed.toList();
                    if (days.isEmpty) {
                      return const AppCard(
                        child: Text('No data for this month yet.'),
                      );
                    }
                    return Column(
                      children: [
                        for (final day in days)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _HistoryRow(
                              date: day.date,
                              energy: day.energyKwh,
                              peak: day.peakPowerW,
                              online: day.online > 0.1,
                              onTap: () =>
                                  context.push('/day-detail?date=${day.date}'),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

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

class _HistoryRow extends StatelessWidget {
  final String date;
  final double energy;
  final int peak;
  final bool online;
  final VoidCallback onTap;
  const _HistoryRow({
    required this.date,
    required this.energy,
    required this.peak,
    required this.online,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(date);
    final label = d == null ? date : DateFormat('EEE d MMM').format(d);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: HelioText.ui(size: 15, weight: FontWeight.w600),
                    ),
                    Text(
                      online ? 'produced' : 'no data',
                      style: HelioText.ui(
                        size: 12,
                        color: online
                            ? HelioColors.positive
                            : HelioColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 30,
                width: 70,
                child: LinearProgressIndicator(
                  value: (energy / 45).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: HelioColors.surfaceMuted,
                  color: HelioColors.accent,
                ),
              ),
              const Spacer(),
              Text(
                '${energy.toStringAsFixed(1)}',
                style: HelioText.ui(size: 18, weight: FontWeight.w700),
              ),
              Text(
                ' kWh',
                style: HelioText.ui(size: 12, color: HelioColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
