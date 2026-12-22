// P-7.8 – Ekran testleri: gerçek uygulama, sahte depolar
import 'dart:async';

import 'package:flutter/material.dart' hide StepState;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nobet_devri/app.dart';
import 'package:nobet_devri/core/di.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/evidence.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/domain/models/handover_item.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/playbook.dart';
import 'package:nobet_devri/domain/models/records.dart';
import 'package:nobet_devri/domain/models/team.dart';
import 'package:nobet_devri/domain/policies/report_policy.dart';
import 'package:nobet_devri/domain/repositories/account_repository.dart';
import 'package:nobet_devri/domain/repositories/handover_repository.dart';
import 'package:nobet_devri/domain/repositories/incident_repository.dart';
import 'package:nobet_devri/domain/repositories/record_repository.dart';
import 'package:nobet_devri/domain/repositories/shift_repository.dart';
import 'package:nobet_devri/domain/role_catalog.dart';

import 'fixtures.dart';

class MockAuth extends Mock implements AuthRepository {}

class MockDirectory extends Mock implements DirectoryRepository {}

class MockShifts extends Mock implements ShiftRepository {}

class MockHandovers extends Mock implements HandoverRepository {}

class MockIncidents extends Mock implements IncidentRepository {}

class MockEvidence extends Mock implements EvidenceRepository {}

class MockEscalations extends Mock implements EscalationRepository {}

class MockPlaybooks extends Mock implements PlaybookRepository {}

class MockNotifications extends Mock implements NotificationRepository {}

class MockReports extends Mock implements ReportRepository {}

final now = DateTime.now();
DateTime ago(int hours) => now.subtract(Duration(hours: hours));

/// Bütün depoları dolu veriyle hazırlar. Testler gereken yanıtı değiştirir.
class World {
  World({required this.user}) {
    getIt.allowReassignment = true;
    registerFallbackValue(const IncidentFilter());
    registerFallbackValue(const AuditFilter());
    registerFallbackValue(ali);
    registerFallbackValue(item(HandoverItemStatus.pending));
    registerFallbackValue(incidentOne);
    registerFallbackValue(handover());
    registerFallbackValue(now);
    registerFallbackValue(Severity.low);
    registerFallbackValue(IncidentStatus.open);
    registerFallbackValue(HandoverDecision.sendBack);
    registerFallbackValue(
        const Indicator(id: '', incidentId: '', type: IndicatorType.md5, value: ''));
    getIt
      ..registerSingleton<AuthRepository>(auth)
      ..registerSingleton<DirectoryRepository>(directory)
      ..registerSingleton<ShiftRepository>(shifts)
      ..registerSingleton<HandoverRepository>(handovers)
      ..registerSingleton<IncidentRepository>(incidents)
      ..registerSingleton<EvidenceRepository>(evidence)
      ..registerSingleton<EscalationRepository>(escalations)
      ..registerSingleton<PlaybookRepository>(playbooks)
      ..registerSingleton<NotificationRepository>(notifications)
      ..registerSingleton<ReportRepository>(reports);
    _stub();
  }

  final AppUser? user;
  final auth = MockAuth();
  final directory = MockDirectory();
  final shifts = MockShifts();
  final handovers = MockHandovers();
  final incidents = MockIncidents();
  final evidence = MockEvidence();
  final escalations = MockEscalations();
  final playbooks = MockPlaybooks();
  final notifications = MockNotifications();
  final reports = MockReports();
  final online = StreamController<bool>.broadcast();
  final session = StreamController<Session>.broadcast();

  late final incidentOne = Incident(
    id: 'i1',
    code: 'OLY-7KQ2MF',
    teamId: 't1',
    title: 'srv-web-01 üzerinde şüpheli oturum açma denemesi sürüyor',
    description: 'Gece 03.00 civarı art arda başarısız giriş görüldü.',
    severity: Severity.high,
    status: IncidentStatus.investigating,
    ownerId: 'ali',
    note: fullNote,
    noteUpdatedAt: ago(1),
    lastActivityAt: ago(2),
    openedAt: ago(9),
    openedBy: 'ali',
    handoverCount: 1,
    lastHandoverAt: ago(7),
    evidenceCount: 1,
  );

  HandoverItem item(HandoverItemStatus status,
          {Severity severity = Severity.high,
          String id = 'i1',
          int corrections = 0}) =>
      HandoverItem(
        handoverId: 'h1',
        incidentId: id,
        incidentTitle: 'srv-web-01 üzerinde şüpheli oturum açma',
        severity: severity,
        status: status,
        note: fullNote,
        rejectedBy: status == HandoverItemStatus.rejected ? 'zeynep' : null,
        rejectReason: status == HandoverItemStatus.rejected ? reason : null,
        correctionCount: corrections,
      );

  Handover handover(
          {HandoverStatus status = HandoverStatus.submitted,
          List<String> pending = const ['h1_i1'],
          int count = 1}) =>
      Handover(
        id: 'h1',
        teamId: 't1',
        fromShiftId: 'gece',
        toShiftId: 'sabah',
        fromUserId: 'ali',
        toUserId: 'zeynep',
        status: status,
        pendingItemIds: pending,
        itemCount: count,
        generalNote: 'Yedekleme bitti.',
        createdAt: ago(1),
        submittedAt: ago(1),
      );

  void showHandover(Handover handover, List<HandoverItem> items) {
    when(() => handovers.watchHandover(any()))
        .thenAnswer((_) => Stream.value(handover));
    when(() => handovers.watchItems(any()))
        .thenAnswer((_) => Stream.value(items));
  }

  void _stub() {
    Stream<Session> sessions() async* {
      final u = user;
      yield switch (u?.status) {
        null => const SignedOut(),
        UserStatus.active => SignedIn(u!),
        UserStatus.pendingApproval => WaitingApproval(u!),
        UserStatus.disabled => const SignedOut('Hesabın kapatıldı.'),
      };
      yield* session.stream;
    }

    final waiting =
        user_('mert', null, team: null, status: UserStatus.pendingApproval);
    final current = shift('gece', 'ali', ShiftStatus.handingOver,
        from: ago(7), to: now.add(const Duration(hours: 1)), open: ['i1']);
    final run = PlaybookRun(
      id: 'r1',
      incidentId: 'i1',
      playbookId: 'p1',
      playbookName: 'Hesaba yönelik deneme saldırısı',
      status: RunStatus.running,
      startedAt: ago(1),
      steps: [
        RunStep(text: 'IP adresini engelle', state: StepState.done, by: 'ali', at: now),
        const RunStep(text: 'Hesap sahibini ara'),
      ],
    );
    final open = Escalation(
      id: 'e1',
      incidentId: 'i1',
      teamId: 't1',
      kind: EscalationKind.handoverRejection,
      handoverItemId: 'h1_i1',
      severityRank: 3,
      status: EscalationStatus.open,
      reason: reason,
      openedBy: 'zeynep',
      openedAt: ago(1),
    );

    when(auth.watchSession).thenAnswer((_) => sessions());
    when(auth.watchOnline).thenAnswer((_) => online.stream);
    when(auth.signOut).thenAnswer((_) async {});
    when(() => directory.watchPeople(any())).thenAnswer((_) =>
        Stream.value([ali, zeynep, kemal, selin, admin, denetci, waiting]));
    when(directory.watchTeams).thenAnswer((_) => Stream.value(
        [const Team(id: 't1', name: 'SOC', currentShiftId: 'gece')]));
    when(directory.watchRoles)
        .thenAnswer((_) => Stream.value(RoleCatalog.all));
    when(() => directory.ensureRoles(any())).thenAnswer((_) async {});

    when(() => shifts.watchCurrent(any()))
        .thenAnswer((_) => Stream.value(current));
    when(() => shifts.watchUpcoming(any())).thenAnswer((_) => Stream.value([
          shift('sabah', 'zeynep', ShiftStatus.planned,
              from: now.add(const Duration(hours: 1)),
              to: now.add(const Duration(hours: 9))),
        ]));
    when(() => shifts.watchShift(any()))
        .thenAnswer((_) => Stream.value(current));
    when(() => shifts.watchShifts(
            teamId: any(named: 'teamId'),
            status: any(named: 'status'),
            from: any(named: 'from'),
            before: any(named: 'before'),
            past: any(named: 'past'),
            limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([current]));

    showHandover(handover(), [item(HandoverItemStatus.pending)]);
    when(() => handovers.watchHandovers(
            teamId: any(named: 'teamId'), limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([handover()]));
    when(() => handovers.watchItemsOfIncident(any(), any())).thenAnswer(
        (_) => Stream.value([item(HandoverItemStatus.accepted)]));

    when(() => incidents.watchIncidents(any(), limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([incidentOne]));
    when(() => incidents.watchIncident(any()))
        .thenAnswer((_) => Stream.value(incidentOne));
    when(() => incidents.watchEvents(any(), limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([
              IncidentEvent(
                  id: 'v1',
                  type: IncidentEventType.comment,
                  actorId: 'ali',
                  at: ago(1),
                  text: 'IP adresi engellendi.'),
              IncidentEvent(
                  id: 'v2',
                  type: IncidentEventType.opened,
                  actorId: 'zeynep',
                  at: ago(9),
                  toValue: 'HIGH'),
            ]));
    when(() => incidents.watchAssets(any())).thenAnswer((_) => Stream.value([
          const Asset(
              id: 'v',
              name: 'srv-web-01',
              type: AssetType.server,
              criticality: Criticality.high)
        ]));
    when(() => incidents.watchIndicators(any())).thenAnswer((_) =>
        Stream.value([
          const Indicator(
              id: 'g',
              incidentId: 'i1',
              type: IndicatorType.ipv4,
              value: '203.0.113.7')
        ]));

    when(() => evidence.watchEvidence(any())).thenAnswer((_) => Stream.value([
          Evidence(
              id: 'k1',
              incidentId: 'i1',
              name: 'auth.log',
              type: EvidenceType.log,
              sha256: 'ab' * 32,
              sourceLocation: 'srv-web-01:/var/log',
              collectedAt: ago(8),
              collectedBy: 'zeynep',
              createdAt: ago(8)),
        ]));
    when(() => evidence.watchCustody(any())).thenAnswer((_) => Stream.value([
          CustodyEvent(
              type: CustodyType.transferred,
              actorId: 'ali',
              reason: 'Devir teslim kabulü',
              fromUserId: 'zeynep',
              toUserId: 'ali',
              at: ago(7)),
        ]));
    when(() => escalations.watchOpen(teamId: any(named: 'teamId')))
        .thenAnswer((_) => Stream.value([open]));
    when(playbooks.watchPlaybooks).thenAnswer((_) => Stream.value([
          Playbook(
              id: 'p1',
              name: 'Hesaba yönelik deneme saldırısı',
              description: '',
              steps: ['IP adresini engelle'])
        ]));
    when(() => playbooks.watchRuns(any()))
        .thenAnswer((_) => Stream.value([run]));
    when(() => notifications.watchMine(any(), limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([
              AppNotification(
                  id: 'n1',
                  type: NotificationType.handoverSubmitted,
                  title: 'ali sana vardiya devrediyor',
                  route: '/devirler/h1/teslim-al',
                  actorId: 'ali',
                  read: false,
                  createdAt: ago(1)),
            ]));
    when(() => notifications.markRead(any())).thenAnswer((_) async {});
    when(() => reports.watchAudit(any(), limit: any(named: 'limit')))
        .thenAnswer((_) => Stream.value([
              AuditLog(
                  id: 'a1',
                  actorId: 'zeynep',
                  action: AuditAction.itemAccepted,
                  targetType: 'handover_item',
                  targetId: 'h1_i1',
                  reason: reason,
                  at: ago(1)),
            ]));
    when(() => reports.summarize(any(),
            teamId: any(named: 'teamId'),
            from: any(named: 'from'),
            to: any(named: 'to')))
        .thenAnswer((_) async => ReportPolicy.summarize(
            incidents: [incidentOne],
            handovers: const [],
            items: [item(HandoverItemStatus.accepted)]));
  }
}

AppUser user_(String uid, UserRole? role,
        {String? team = 't1', UserStatus status = UserStatus.active}) =>
    user(uid, role, team: team, status: status);

/// Uygulamayı açar ve verilen yola gider.
Future<void> openApp(
  WidgetTester tester, {
  String? path,
  Size size = const Size(360, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  await initializeDateFormatting('tr');
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const NobetDevriApp());
  await settle(tester);
  if (path != null) {
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    (app.routerConfig! as dynamic).go(path);
    await settle(tester);
  }
}

/// Panelde 30 saniyede bir çalışan sayaç olduğu için pumpAndSettle beklenmez.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Ağacı kapatır; açık zamanlayıcı kalmaz.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}
