// P-6.2 – Firestore belgesi -> domain modeli
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/evidence.dart';
import '../domain/models/handover.dart';
import '../domain/models/handover_item.dart';
import '../domain/models/handover_note.dart';
import '../domain/models/incident.dart';
import '../domain/models/playbook.dart';
import '../domain/models/records.dart';
import '../domain/models/shift.dart';
import '../domain/models/team.dart';
import 'store.dart';

DateTime? _time(Object? value) => (value as Timestamp?)?.toDate();

/// Yeni yazılan belgenin sunucu zamanı henüz gelmemiş olabilir.
DateTime _timeOrNow(Object? value) => _time(value) ?? DateTime.now();

T? _optional<T extends Coded>(List<T> values, Object? code) =>
    code == null ? null : fromCode(values, code as String);

T _coded<T extends Coded>(List<T> values, Object? code) =>
    fromCode(values, code as String);

List<String> _strings(Object? value) => [...(value as List? ?? const [])];

AppUser toUser(String id, Json d) => AppUser(
      uid: id,
      displayName: d['displayName'] as String,
      email: d['email'] as String? ?? '',
      role: _optional(UserRole.values, d['role']),
      teamId: d['teamId'] as String?,
      status: _coded(UserStatus.values, d['status']),
      theme: _coded(ThemePreference.values, d['themeMode'] ?? 'system'),
    );

RoleInfo toRole(String id, Json d) => RoleInfo(
      role: fromCode(UserRole.values, id),
      label: d['label'] as String,
      description: d['description'] as String,
      menu: _strings(d['menu']),
    );

Team toTeam(String id, Json d) => Team(
      id: id,
      name: d['name'] as String,
      archived: d['archived'] as bool,
      currentShiftId: d['currentShiftId'] as String?,
    );

Shift toShift(String id, Json d) => Shift(
      id: id,
      teamId: d['teamId'] as String,
      name: d['name'] as String,
      ownerId: d['ownerId'] as String,
      startsAt: _timeOrNow(d['startsAt']),
      endsAt: _timeOrNow(d['endsAt']),
      status: _coded(ShiftStatus.values, d['status']),
      openIncidentIds: _strings(d['openIncidentIds']),
      handoverId: d['handoverId'] as String?,
      incomingHandoverId: d['incomingHandoverId'] as String?,
    );

Handover toHandover(String id, Json d) => Handover(
      id: id,
      teamId: d['teamId'] as String,
      fromShiftId: d['fromShiftId'] as String,
      toShiftId: d['toShiftId'] as String,
      fromUserId: d['fromUserId'] as String,
      toUserId: d['toUserId'] as String,
      status: _coded(HandoverStatus.values, d['status']),
      generalNote: d['generalNote'] as String,
      pendingItemIds: _strings(d['pendingItemIds']),
      itemCount: d['itemCount'] as int,
      emptyConfirmed: d['emptyConfirmed'] as bool,
      createdAt: _time(d['createdAt']),
      submittedAt: _time(d['submittedAt']),
      completedAt: _time(d['completedAt']),
    );

HandoverNote _note(Json d) => HandoverNote(
      summary: d['summary'] as String,
      nextStep: d['nextStep'] as String,
      riskAndCondition: d['riskAndCondition'] as String,
    );

Json fromNote(HandoverNote n) => {
      'summary': n.summary.trim(),
      'nextStep': n.nextStep.trim(),
      'riskAndCondition': n.riskAndCondition.trim(),
    };

HandoverItem toItem(String id, Json d) => HandoverItem(
      handoverId: d['handoverId'] as String,
      incidentId: d['incidentId'] as String,
      incidentTitle: d['incidentTitle'] as String,
      severity: _coded(Severity.values, d['severity']),
      status: _coded(HandoverItemStatus.values, d['status']),
      note: _note(d),
      readBack: d['readBack'] as String?,
      rejectReason: d['rejectReason'] as String?,
      rejectedBy: d['rejectedBy'] as String?,
      decision: _optional(HandoverDecision.values, d['decision']),
      decisionReason: d['decisionReason'] as String?,
      decidedBy: d['decidedBy'] as String?,
      correctionCount: d['correctionCount'] as int,
      updatedAt: _time(d['updatedAt']),
    );

Json fromNewItem(HandoverItem item, String teamId) => {
      'handoverId': item.handoverId,
      'incidentId': item.incidentId,
      'teamId': teamId,
      'incidentTitle': item.incidentTitle,
      'severity': item.severity.code,
      'status': item.status.code,
      ...fromNote(item.note),
      'readBack': null,
      'rejectReason': null,
      'rejectedBy': null,
      'decision': null,
      'decisionReason': null,
      'decidedBy': null,
      'settledBy': null,
      'correctionCount': 0,
      'createdAt': serverNow,
      'updatedAt': serverNow,
      'lastAuditId': null,
    };

Incident toIncident(String id, Json d) => Incident(
      id: id,
      code: d['code'] as String,
      teamId: d['teamId'] as String,
      title: d['title'] as String,
      description: d['description'] as String,
      severity: _coded(Severity.values, d['severity']),
      status: _coded(IncidentStatus.values, d['status']),
      ownerId: d['ownerId'] as String,
      ownerShiftId: d['ownerShiftId'] as String?,
      activeItemId: d['activeItemId'] as String?,
      note: _note(Json.from(d['note'] as Map)),
      noteUpdatedAt: _time(d['noteUpdatedAt']),
      lastActivityAt: _time(d['lastActivityAt']),
      handoverCount: d['handoverCount'] as int,
      lastHandoverAt: _time(d['lastHandoverAt']),
      evidenceCount: d['evidenceCount'] as int,
      indicatorCount: d['indicatorCount'] as int,
      assetCount: d['assetCount'] as int,
      outcome: _optional(IncidentOutcome.values, d['outcome']),
      rootCause: d['rootCause'] as String?,
      lessons: d['lessons'] as String?,
      duplicateOfId: d['duplicateOfId'] as String?,
      openedAt: _time(d['openedAt']),
      closedAt: _time(d['closedAt']),
      openedBy: d['openedBy'] as String,
      closedBy: d['closedBy'] as String?,
    );

IncidentEvent toEvent(String id, Json d) => IncidentEvent(
      id: id,
      type: _coded(IncidentEventType.values, d['type']),
      actorId: d['actorId'] as String,
      at: _timeOrNow(d['at']),
      text: d['text'] as String,
      fromValue: d['fromValue'] as String?,
      toValue: d['toValue'] as String?,
    );

Evidence toEvidence(String id, Json d) => Evidence(
      id: id,
      incidentId: d['incidentId'] as String,
      name: d['name'] as String,
      type: _coded(EvidenceType.values, d['type']),
      sha256: d['sha256'] as String,
      sourceLocation: d['sourceLocation'] as String,
      description: d['description'] as String,
      collectedAt: _timeOrNow(d['collectedAt']),
      collectedBy: d['collectedBy'] as String,
      voided: d['voided'] as bool,
      voidReason: d['voidReason'] as String?,
      voidedBy: d['voidedBy'] as String?,
      createdAt: _time(d['createdAt']),
    );

CustodyEvent toCustody(String id, Json d) => CustodyEvent(
      id: id,
      type: _coded(CustodyType.values, d['type']),
      actorId: d['actorId'] as String,
      reason: d['reason'] as String,
      evidenceId: d['evidenceId'] as String?,
      fromUserId: d['fromUserId'] as String?,
      toUserId: d['toUserId'] as String?,
      at: _timeOrNow(d['at']),
    );

Asset toAsset(String id, Json d) => Asset(
      id: id,
      name: d['name'] as String,
      type: _coded(AssetType.values, d['type']),
      criticality: _coded(Criticality.values, d['criticality']),
    );

Indicator toIndicator(String id, Json d) => Indicator(
      id: id,
      incidentId: d['incidentId'] as String,
      type: _coded(IndicatorType.values, d['type']),
      value: d['value'] as String,
    );

Playbook toPlaybook(String id, Json d) => Playbook(
      id: id,
      name: d['name'] as String,
      description: d['description'] as String,
      steps: _strings(d['steps']),
      archived: d['archived'] as bool,
      runCount: d['runCount'] as int,
    );

PlaybookRun toRun(String id, Json d) => PlaybookRun(
      id: id,
      incidentId: d['incidentId'] as String,
      playbookId: d['playbookId'] as String,
      playbookName: d['playbookName'] as String,
      status: _coded(RunStatus.values, d['status']),
      abortReason: d['abortReason'] as String?,
      startedAt: _time(d['startedAt']),
      steps: [
        for (final s in d['steps'] as List)
          RunStep(
            text: s['text'] as String,
            state: _coded(StepState.values, s['state']),
            note: s['note'] as String,
            by: s['by'] as String?,
            at: _time(s['at']),
          ),
      ],
    );

List<Json> fromSteps(List<RunStep> steps) => [
      for (final s in steps)
        {
          'text': s.text,
          'state': s.state.code,
          'note': s.note,
          'by': s.by,
          // Liste içinde sunucu zamanı kullanılamaz; Firestore izin vermez.
          'at': s.at == null ? null : Timestamp.fromDate(s.at!),
        },
    ];

Escalation toEscalation(String id, Json d) => Escalation(
      id: id,
      incidentId: d['incidentId'] as String,
      teamId: d['teamId'] as String,
      kind: _coded(EscalationKind.values, d['kind']),
      handoverItemId: d['handoverItemId'] as String?,
      severityRank: d['severityRank'] as int,
      status: _coded(EscalationStatus.values, d['status']),
      reason: d['reason'] as String,
      openedBy: d['openedBy'] as String,
      openedAt: _timeOrNow(d['openedAt']),
      decision: d['decision'] as String?,
      decidedBy: d['decidedBy'] as String?,
    );

AppNotification toNotification(String id, Json d) => AppNotification(
      id: id,
      type: _coded(NotificationType.values, d['type']),
      title: d['title'] as String,
      route: d['route'] as String,
      actorId: d['actorId'] as String,
      read: d['read'] as bool,
      createdAt: _timeOrNow(d['createdAt']),
    );

AuditLog toAudit(String id, Json d) => AuditLog(
      id: id,
      actorId: d['actorId'] as String,
      action: _coded(AuditAction.values, d['action']),
      targetType: d['targetType'] as String,
      targetId: d['targetId'] as String,
      teamId: d['teamId'] as String?,
      reason: d['reason'] as String,
      at: _timeOrNow(d['at']),
    );
