// P-7.2 – Yollar ve role göre yönlendirme (FR-02, FR-12, FR-13)
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../domain/policies/access_policy.dart';
import '../domain/repositories/account_repository.dart';
import '../presentation/dashboard/dashboard_screen.dart';
import '../presentation/decisions/decisions_screen.dart';
import '../presentation/evidence/evidence_screen.dart';
import '../presentation/handover/handover_history_screen.dart';
import '../presentation/handover/handover_screens.dart';
import '../presentation/incidents/incident_detail_screen.dart';
import '../presentation/incidents/incident_list_screen.dart';
import '../presentation/management/management_screen.dart';
import '../presentation/notifications/notifications_screen.dart';
import '../presentation/playbooks/playbook_screens.dart';
import '../presentation/reports/reports_screen.dart';
import '../presentation/session/auth_screens.dart';
import '../presentation/session/profile_screen.dart';
import '../presentation/session/session_cubit.dart';
import '../presentation/shifts/shift_screens.dart';

/// Oturuma göre gidilmesi gereken yol; olduğu yerde kalacaksa null.
String? redirectFor(Session session, String path) {
  final onAuthPage = AuthRoutes.all.contains(path);
  switch (session) {
    case SessionLoading():
      return path == AuthRoutes.splash ? null : AuthRoutes.splash;
    case SignedOut():
      final open = path == AuthRoutes.signIn || path == AuthRoutes.register;
      return open ? null : AuthRoutes.signIn;
    case WaitingApproval():
      return path == AuthRoutes.waiting ? null : AuthRoutes.waiting;
    case SignedIn(:final user):
      if (onAuthPage) return Screens.dashboard;
      if (path == AuthRoutes.forbidden) return null;
      return AccessPolicy.canOpen(user.role!, path)
          ? null
          : AuthRoutes.forbidden;
  }
}

class _SessionListenable extends ChangeNotifier {
  _SessionListenable(SessionCubit session) {
    _sub = session.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Session> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

GoRouter createRouter(SessionCubit session) {
  GoRoute page(String path, Widget Function(GoRouterState state) build) =>
      GoRoute(path: path, builder: (_, state) => build(state));
  String id(GoRouterState state) => state.pathParameters['id']!;

  /// Alt menü sekmeleri geçiş animasyonu olmadan açılır.
  GoRoute tab(String path, Widget child) => GoRoute(
      path: path,
      pageBuilder: (_, state) =>
          NoTransitionPage(key: state.pageKey, child: child));

  return GoRouter(
    initialLocation: AuthRoutes.splash,
    refreshListenable: _SessionListenable(session),
    redirect: (_, state) => redirectFor(session.state, state.uri.path),
    routes: [
      tab(AuthRoutes.splash, const SplashScreen()),
      tab(AuthRoutes.signIn, const SignInScreen()),
      tab(AuthRoutes.register, const RegisterScreen()),
      tab(AuthRoutes.waiting, const WaitingScreen()),
      tab(AuthRoutes.forbidden, const ForbiddenScreen()),
      tab(Screens.dashboard, const DashboardScreen()),
      tab(Screens.shifts, const ShiftListScreen()),
      page('${Screens.shifts}/:id', (s) => ShiftDetailScreen(id(s))),
      tab(Screens.handovers, const HandoverHistoryScreen()),
      page('${Screens.handovers}/:id', (s) => HandoverDetailScreen(id(s))),
      page('${Screens.handovers}/:id/hazirla',
          (s) => PrepareHandoverScreen(id(s))),
      page('${Screens.handovers}/:id/teslim-al',
          (s) => ReceiveHandoverScreen(id(s))),
      tab(Screens.incidents, const IncidentListScreen()),
      page(Screens.newIncident, (_) => const NewIncidentScreen()),
      page('${Screens.incidents}/:id', (s) => IncidentDetailScreen(id(s))),
      page('${Screens.incidents}/:id/kanitlar', (s) => EvidenceScreen(id(s))),
      page('${Screens.incidents}/:id/playbook',
          (s) => PlaybookRunsScreen(id(s))),
      tab(Screens.decisions, const DecisionsScreen()),
      tab(Screens.playbooks, const PlaybookListScreen()),
      tab(Screens.notifications, const NotificationsScreen()),
      tab(Screens.management, const ManagementScreen()),
      tab(Screens.reports, const ReportsScreen()),
      tab(Screens.profile, const ProfileScreen()),
    ],
  );
}
