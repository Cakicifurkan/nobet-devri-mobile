// P-4.6 – Testlerin ortak kişileri ve kayıtları
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover_note.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/models/team.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

const reason = 'Özet eksik, hangi sunucunun etkilendiği yazmıyor.';

const fullNote = HandoverNote(
  summary: 'Şüpheli oturum açma denemeleri sürüyor.',
  nextStep: 'VPN kayıtlarını incele.',
  riskAndCondition: 'Deneme sayısı 100 olursa hesabı kilitle.',
);

AppUser user(String uid, UserRole? role,
        {String? team = 't1', UserStatus status = UserStatus.active}) =>
    AppUser(
        uid: uid, displayName: uid, role: role, teamId: team, status: status);

final ali = user('ali', UserRole.analyst);
final zeynep = user('zeynep', UserRole.analyst);
final kemal = user('kemal', UserRole.seniorAnalyst);
final selin = user('selin', UserRole.seniorAnalyst);
final admin = user('admin', UserRole.admin, team: null);
final denetci = user('denetci', UserRole.auditor, team: null);

const team = Team(id: 't1', name: 'SOC');
final t0 = DateTime.utc(2026, 12, 22, 20);

Incident incident(
  String id, {
  Severity severity = Severity.medium,
  HandoverNote note = fullNote,
  String owner = 'ali',
  IncidentStatus status = IncidentStatus.investigating,
  String? activeItemId,
  int evidenceCount = 0,
  IncidentOutcome? outcome,
  DateTime? openedAt,
  DateTime? closedAt,
  DateTime? noteUpdatedAt,
  DateTime? lastActivityAt,
}) =>
    Incident(
      id: id,
      teamId: 't1',
      title: 'Olay $id',
      severity: severity,
      status: status,
      ownerId: owner,
      note: note,
      activeItemId: activeItemId,
      evidenceCount: evidenceCount,
      outcome: outcome,
      openedAt: openedAt,
      closedAt: closedAt,
      noteUpdatedAt: noteUpdatedAt,
      lastActivityAt: lastActivityAt,
    );

Shift shift(
  String id,
  String owner,
  ShiftStatus status, {
  List<String> open = const [],
  DateTime? from,
  DateTime? to,
  String name = 'Gece',
  String? incomingHandoverId,
}) =>
    Shift(
      id: id,
      teamId: 't1',
      name: name,
      ownerId: owner,
      startsAt: from ?? t0,
      endsAt: to ?? t0.add(const Duration(hours: 8)),
      status: status,
      openIncidentIds: open,
      incomingHandoverId: incomingHandoverId,
    );

Matcher violates(String rule) =>
    throwsA(isA<RuleViolation>().having((e) => e.rule, 'rule', rule));
