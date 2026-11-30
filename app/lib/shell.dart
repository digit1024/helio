import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'state/providers.dart';
import 'theme.dart';
import 'widgets/logo.dart';

class NavDest {
  final String path;
  final String label;
  final IconData icon;
  const NavDest(this.path, this.label, this.icon);
}

final destinations = [
  NavDest('/today', 'Today', Icons.speed),
  NavDest('/insights', 'Insights', Icons.show_chart),
  NavDest('/history', 'History', Icons.history),
  NavDest('/settings', 'Settings', Icons.settings),
];

class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  final String location;
  const AppShell({super.key, required this.child, required this.location});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    final state = ref.read(statusProvider).asData?.value.state;
    final dur = Duration(seconds: state == 'Night' ? 120 : 20);
    _t = Timer(dur, () {
      if (!mounted) return;
      _refresh();
      _schedule();
    });
  }

  void _refresh() {
    // invalidate => refresh in place; AsyncValue keeps previous data (no shimmer/relaunch)
    ref.invalidate(statusProvider);
    ref.invalidate(todayProvider);
    ref.invalidate(scrapersProvider);
    ref.invalidate(summaryProvider);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  int get _index {
    final i = destinations.indexWhere(
      (d) => widget.location.startsWith(d.path),
    );
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Logo(size: 26),
            const SizedBox(width: 8),
            Text('Helio', style: HelioText.display(size: 22)),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (i) =>
                      context.go(destinations[i].path),
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: HelioColors.accent.withValues(alpha: 0.14),
                  selectedIconTheme: const IconThemeData(
                    color: HelioColors.accentDeep,
                  ),
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.icon),
                        label: Text(d.label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: HelioColors.border),
                Expanded(child: widget.child),
              ],
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: widget.child,
              ),
            ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => context.go(destinations[i].path),
              destinations: [
                for (final d in destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.icon),
                    label: d.label,
                  ),
              ],
            ),
    );
  }
}
