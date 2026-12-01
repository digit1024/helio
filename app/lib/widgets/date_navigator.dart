import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme.dart';

enum DateScope { day, month, year }

/// A compact prev / label / next pill. Tapping the label opens a date picker.
/// Navigation never goes into the future.
class DateNavigator extends StatelessWidget {
  final DateScope scope;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  const DateNavigator({
    super.key,
    required this.scope,
    required this.value,
    required this.onChanged,
  });

  DateTime get _now => DateTime.now();

  DateTime _shift(int n) => switch (scope) {
    DateScope.day => DateTime(value.year, value.month, value.day + n),
    DateScope.month => DateTime(value.year, value.month + n, 1),
    DateScope.year => DateTime(value.year + n, value.month, value.day),
  };

  bool get _isCurrent => switch (scope) {
    DateScope.day =>
      value.year == _now.year &&
          value.month == _now.month &&
          value.day == _now.day,
    DateScope.month => value.year == _now.year && value.month == _now.month,
    DateScope.year => value.year == _now.year,
  };

  String get _label => switch (scope) {
    DateScope.day => DateFormat('EEE d MMM yyyy').format(value),
    DateScope.month => DateFormat('MMMM yyyy').format(value),
    DateScope.year => DateFormat('yyyy').format(value),
  };

  Future<void> _pick(BuildContext context) async {
    final first = DateTime(scope == DateScope.year ? 2015 : 2020);
    final init = value.isAfter(_now) ? _now : value;
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: first,
      lastDate: _now,
      helpText: scope == DateScope.year ? 'Pick a year' : 'Pick a date',
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final chevron = IconThemeData(size: 20, color: HelioColors.textSecondary);
    return Container(
      decoration: BoxDecoration(
        color: HelioColors.surfaceMuted,
        borderRadius: BorderRadius.circular(30),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => onChanged(_shift(-1)),
            icon: Icon(Icons.chevron_left, color: chevron.color),
            tooltip: 'Previous',
          ),
          InkWell(
            onTap: () => _pick(context),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_icon, size: 16, color: HelioColors.accent),
                  const SizedBox(width: 6),
                  Text(
                    _label,
                    style: HelioText.ui(size: 14, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: _isCurrent ? null : () => onChanged(_shift(1)),
            icon: Icon(
              Icons.chevron_right,
              color: _isCurrent ? HelioColors.border : chevron.color,
            ),
            tooltip: 'Next',
          ),
        ],
      ),
    );
  }

  IconData get _icon => switch (scope) {
    DateScope.day => Icons.calendar_today_rounded,
    DateScope.month => Icons.calendar_month_rounded,
    DateScope.year => Icons.date_range_rounded,
  };
}
