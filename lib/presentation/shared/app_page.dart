// P-7.2 – Her ekranın çerçevesi: üst çubuk, bildirim zili, menü, çevrimdışı şeridi
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../domain/models/records.dart';
import '../../domain/policies/access_policy.dart';
import '../session/session_cubit.dart';
import '../session/status_cubits.dart';
import 'load_cubit.dart';

class _MenuItem {
  const _MenuItem(this.label, this.icon, this.selected);
  final String label;
  final IconData icon;
  final IconData selected;
}

const _menu = {
  Screens.dashboard: _MenuItem('Panel', Icons.home_outlined, Icons.home),
  Screens.shifts: _MenuItem('Vardiyalar', Icons.schedule, Icons.watch_later),
  Screens.incidents: _MenuItem(
      'Olaylar', Icons.report_gmailerrorred, Icons.report),
  Screens.handovers: _MenuItem('Devirler', Icons.swap_horiz, Icons.swap_horiz),
  Screens.decisions: _MenuItem('Kararlar', Icons.gavel_outlined, Icons.gavel),
  Screens.notifications: _MenuItem(
      'Bildirimler', Icons.notifications_outlined, Icons.notifications),
  Screens.management: _MenuItem(
      'Yönetim', Icons.manage_accounts_outlined, Icons.manage_accounts),
  Screens.reports: _MenuItem('Raporlar', Icons.bar_chart, Icons.bar_chart),
  Screens.profile: _MenuItem('Profil', Icons.person_outline, Icons.person),
};

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.floating,
    this.bottom,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? floating;

  /// Ekranın altına sabitlenen işlem çubuğu.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final role = context.me.role!;
    final items = context.directory
        .role(role)
        .menu
        .where((p) => _menu.containsKey(p) && AccessPolicy.canOpen(role, p))
        .toList();
    final index = items.indexOf(path);
    final isRoot = index >= 0;
    final wide = MediaQuery.sizeOf(context).width >= AppTheme.railWidth;

    final content = Column(
      children: [
        const _OfflineStrip(),
        Expanded(child: body),
        if (bottom != null)
          SafeArea(
            top: false,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: context.scheme.outlineVariant)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Gap.m),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: SizedBox(width: double.infinity, child: bottom),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          ...actions,
          if (path != Screens.notifications) const _Bell(),
          const SizedBox(width: Gap.s),
        ],
      ),
      floatingActionButton: floating,
      bottomNavigationBar: isRoot && !wide
          ? NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => context.go(items[i]),
              destinations: [
                for (final p in items)
                  NavigationDestination(
                    icon: Icon(_menu[p]!.icon),
                    selectedIcon: Icon(_menu[p]!.selected),
                    label: _menu[p]!.label,
                  ),
              ],
            )
          : null,
      body: isRoot && wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (i) => context.go(items[i]),
                  destinations: [
                    for (final p in items)
                      NavigationRailDestination(
                        icon: Icon(_menu[p]!.icon),
                        selectedIcon: Icon(_menu[p]!.selected),
                        label: Text(_menu[p]!.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<NotificationsCubit, LoadState<List<AppNotification>>>(
        builder: (context, state) {
          final unread =
              state.valueOrNull?.where((n) => !n.read).length ?? 0;
          return IconButton(
            tooltip: unread == 0
                ? 'Bildirimler'
                : 'Bildirimler, $unread okunmamış',
            onPressed: () => context.push(Screens.notifications),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text(unread > 19 ? '20+' : '$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
          );
        },
      );
}

/// SD-12
class _OfflineStrip extends StatelessWidget {
  const _OfflineStrip();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OnlineCubit, bool>(builder: (context, online) {
        if (online) return const SizedBox.shrink();
        return Semantics(
          liveRegion: true,
          child: Container(
            width: double.infinity,
            color: context.scheme.secondaryContainer,
            padding:
                const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.s),
            child: Text(
              'Çevrimdışı. Son kaydedilen bilgileri görüyorsun; '
              'değişiklik yapmak için internet gerekli.',
              style: TextStyle(color: context.scheme.onSecondaryContainer),
            ),
          ),
        );
      });
}
