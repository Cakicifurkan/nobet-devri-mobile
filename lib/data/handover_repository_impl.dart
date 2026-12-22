// P-6.5 – Devir teslim. Kurallar HandoverPolicy'dedir; burası yalnızca okur ve yazar.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/handover.dart';
import '../domain/models/handover_item.dart';
import '../domain/models/incident.dart';
import '../domain/models/shift.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/evidence_policy.dart';
import '../domain/policies/handover_policy.dart';
import '../domain/policies/shift_policy.dart';
import '../domain/repositories/handover_repository.dart';
import '../domain/rule_violation.dart';
import '../domain/validation/limits.dart';
import 'mappers.dart';
import 'recipients.dart';
import 'shift_repository_impl.dart';
import 'store.dart';

class FirestoreHandoverRepository implements HandoverRepository {
  FirestoreHandoverRepository(this._store) : _recipients = Recipients(_store);

  final Store _store;
  final Recipients _recipients;

  CollectionReference<Json> get _items => _store.db.collection(Col.items);

  @override
  Stream<List<Handover>> watchHandovers({String? teamId, required int limit}) {
    Query<Json> query = _store.db.collection(Col.handovers);
    if (teamId != null) query = query.where('teamId', isEqualTo: teamId);
    return _store.watchQuery(
        query.orderBy('createdAt', descending: true).limit(limit), toHandover);
  }

  @override
  Stream<Handover?> watchHandover(String id) =>
      _store.watchDoc(Col.handovers, id, toHandover);

  @override
  Stream<List<HandoverItem>> watchItems(Handover handover) => _store
      .watchQuery(
          _items
              .where('teamId', isEqualTo: handover.teamId)
              .where('handoverId', isEqualTo: handover.id),
          toItem)
      .map((items) => items
        ..sort((a, b) => b.severity.rank.compareTo(a.severity.rank)));

  @override
  Stream<List<HandoverItem>> watchItemsOfIncident(
          String teamId, String incidentId) =>
      _store.watchQuery(
          _items
              .where('teamId', isEqualTo: teamId)
              .where('incidentId', isEqualTo: incidentId)
              .orderBy('createdAt', descending: true)
              .limit(20),
          toItem);

  // ------------------------------------------------------------- Başlatma

  @override
  Future<String> start(AppUser actor) async {
    final teamId = actor.teamId!;
    final upcoming = await _store.fetch(
        FirestoreShiftRepository.upcoming(_store, teamId), toShift);
    // Kendi sonraki vardiyası ve süresi geçmiş plan sıradaki sayılmaz.
    final nextId = ShiftPolicy.nextFor(
      current: null,
      upcoming: upcoming.where((s) => s.ownerId != actor.uid),
      now: DateTime.now(),
    )?.id;
    if (nextId == null) await _reportMissingShift(actor);
    await _adoptLooseIncidents(actor, teamId);

    final handoverId = _store.newId(Col.handovers);
    return _store.run((tx) async {
      final current = await _currentShift(tx, teamId);
      final next =
          nextId == null ? null : await tx.read(Col.shifts, nextId, toShift);
      final incidents = [
        for (final id in current.openIncidentIds)
          await tx.read(Col.incidents, id, toIncident),
      ];
      final draft = HandoverPolicy.start(
        actor: actor,
        handoverId: handoverId,
        current: current,
        next: next,
        openIncidents: incidents,
      );
      final h = draft.handover;
      tx
        ..create(Col.handovers, h.id, {
          'teamId': h.teamId,
          'fromShiftId': h.fromShiftId,
          'toShiftId': h.toShiftId,
          'fromUserId': h.fromUserId,
          'toUserId': h.toUserId,
          'status': h.status.code,
          'generalNote': '',
          'pendingItemIds': h.pendingItemIds,
          'itemCount': h.itemCount,
          'emptyConfirmed': false,
          'createdAt': serverNow,
          'submittedAt': null,
          'completedAt': null,
          'lastAuditId': null,
        })
        ..update(Col.shifts, h.fromShiftId, {
          'status': draft.fromShift.status.code,
          'handoverId': h.id,
        })
        ..update(Col.shifts, h.toShiftId, {'incomingHandoverId': h.id});
      for (final item in draft.items) {
        tx
          ..create(Col.items, item.id, fromNewItem(item, h.teamId))
          ..update(Col.incidents, item.incidentId, {'activeItemId': item.id});
      }
      return h.id;
    });
  }

  Future<Shift> _currentShift(Tx tx, String teamId) async {
    final team = await tx.read(Col.teams, teamId, toTeam);
    final id = team.currentShiftId;
    if (id == null) {
      throw const RuleViolation(
          'IK-01', 'Ekibin yürürlükte vardiyası yok.');
    }
    return tx.read(Col.shifts, id, toShift);
  }

  /// SD-06: planlama yöneticinin işidir; nöbetçi beklerken haberi olsun.
  Future<void> _reportMissingShift(AppUser actor) async {
    final admins = await _recipients.admins();
    await _store.run((tx) async => tx.notify(
          actor,
          admins,
          NotificationType.nextShiftMissing,
          title: '${actor.displayName}: sonraki vardiya planlanmamış',
          route: Screens.shifts,
        ));
    throw const RuleViolation('SD-06',
        'Sonraki vardiya planlanmamış. Yöneticiye haber verildi.');
  }

  /// Nöbet dışındayken üstlenilen olaylar vardiya listesinde yoktur. Devirde
  /// unutulmasınlar diye önce listeye bağlanır (IK-04).
  Future<void> _adoptLooseIncidents(AppUser actor, String teamId) async {
    final mine = await _store.fetch(
        _store.db
            .collection(Col.incidents)
            .where('teamId', isEqualTo: teamId)
            .where('ownerId', isEqualTo: actor.uid),
        toIncident);
    for (final candidate in mine.where((i) => i.status.isOpen)) {
      await _store.run((tx) async {
        final shift = await _currentShift(tx, teamId);
        final incident =
            await tx.read(Col.incidents, candidate.id, toIncident);
        final loose = shift.ownerId == actor.uid &&
            shift.status == ShiftStatus.active &&
            incident.ownerId == actor.uid &&
            incident.status.isOpen &&
            !shift.openIncidentIds.contains(incident.id);
        if (!loose) return;
        if (shift.openIncidentIds.length >= Limits.maxOpenIncidents) {
          throw const RuleViolation('SD-25',
              'Üstünde 50 açık olay var. Önce bir kısmını kıdemli analist atamalı.');
        }
        tx
          ..update(Col.incidents, incident.id, {'ownerShiftId': shift.id})
          ..update(Col.shifts, shift.id, {
            'openIncidentIds': [...shift.openIncidentIds, incident.id],
          });
      });
    }
  }

  // -------------------------------------------------------------- Hazırlama

  @override
  Future<void> saveGeneralNote(AppUser actor, String handoverId, String note) =>
      _store.run((tx) async {
        if (!Limits.generalNote.accepts(note)) {
          throw RuleViolation('FR-29', Limits.generalNote.message);
        }
        tx.update(Col.handovers, handoverId, {'generalNote': note.trim()});
      });

  @override
  Future<void> submit(AppUser actor, String handoverId, String generalNote) =>
      _store.run((tx) async {
        final stored = await tx.read(Col.handovers, handoverId, toHandover);
        final handover = stored.copyWith(generalNote: generalNote.trim());
        final fromShift =
            await tx.read(Col.shifts, handover.fromShiftId, toShift);
        final items = [
          for (final id in handover.pendingItemIds)
            await tx.read(Col.items, id, toItem),
        ];
        final sent = HandoverPolicy.submit(
            actor: actor,
            handover: handover,
            items: items,
            fromShift: fromShift);
        tx.update(Col.handovers, handoverId, {
          'status': sent.handover.status.code,
          'generalNote': sent.handover.generalNote,
          'submittedAt': serverNow,
        });
        for (final item in sent.items) {
          tx.update(Col.items, item.id,
              {'status': item.status.code, 'updatedAt': serverNow});
        }
        tx.notify(actor, [handover.toUserId],
            NotificationType.handoverSubmitted,
            title: '${actor.displayName} sana vardiya devrediyor',
            route: Screens.receiveHandover(handoverId));
      });

  @override
  Future<void> submitItem(AppUser actor, HandoverItem item) =>
      _store.run((tx) async {
        final handover =
            await tx.read(Col.handovers, item.handoverId, toHandover);
        final current = await tx.read(Col.items, item.id, toItem);
        final step = HandoverPolicy.submitItem(
            actor: actor, handover: handover, item: current);
        tx
          ..update(Col.items, item.id,
              {'status': step.item.status.code, 'updatedAt': serverNow})
          ..notify(actor, [handover.toUserId],
              NotificationType.handoverSubmitted,
              title: 'Yeni devir kalemi: ${item.incidentTitle}',
              route: Screens.receiveHandover(handover.id));
      });

  @override
  Future<void> cancel(AppUser actor, String handoverId) =>
      _store.run((tx) async {
        final handover = await tx.read(Col.handovers, handoverId, toHandover);
        final fromShift =
            await tx.read(Col.shifts, handover.fromShiftId, toShift);
        final items = [
          for (final id in handover.pendingItemIds)
            await tx.read(Col.items, id, toItem),
        ];
        final result = HandoverPolicy.cancel(
            actor: actor,
            handover: handover,
            items: items,
            fromShift: fromShift);
        tx
          ..update(Col.handovers, handoverId, {
            'status': result.handover.status.code,
            'pendingItemIds': <String>[],
          })
          ..update(Col.shifts, handover.fromShiftId,
              {'status': result.fromShift.status.code})
          ..update(
              Col.shifts, handover.toShiftId, {'incomingHandoverId': null});
        for (final item in items) {
          tx.update(Col.incidents, item.incidentId, {'activeItemId': null});
        }
      });

  // ------------------------------------------------------------ Teslim alma

  @override
  Future<void> accept(AppUser actor, HandoverItem item, String readBack) =>
      _store.run((tx) async {
        final s = await _Situation.read(tx, item, withShifts: true);
        final step = HandoverPolicy.accept(
            actor: actor,
            handover: s.handover,
            item: s.item,
            readBack: readBack);
        final auditId = tx.audit(actor, AuditAction.itemAccepted,
            targetType: 'handover_item',
            targetId: item.id,
            teamId: s.handover.teamId,
            reason: step.item.readBack ?? '');
        tx.update(Col.items, item.id, {
          'status': step.item.status.code,
          'readBack': step.item.readBack,
          'updatedAt': serverNow,
          'lastAuditId': auditId,
        });
        _moveOwnership(tx, actor, s, step,
            auditId: auditId, reason: 'Devir teslim kabulü');
      });

  @override
  Future<void> reject(AppUser actor, HandoverItem item, String reason) async {
    final judges = await _recipients.judges(item, actor);
    await _store.run((tx) async {
      final s = await _Situation.read(tx, item);
      final step = HandoverPolicy.reject(
          actor: actor, handover: s.handover, item: s.item, reason: reason);
      final auditId = tx.audit(actor, AuditAction.itemRejected,
          targetType: 'handover_item',
          targetId: item.id,
          teamId: s.handover.teamId,
          reason: reason);
      tx
        ..update(Col.items, item.id, {
          'status': step.item.status.code,
          'rejectReason': step.item.rejectReason,
          'rejectedBy': step.item.rejectedBy,
          'updatedAt': serverNow,
          'lastAuditId': auditId,
        })
        ..create(Col.escalations, escalationId(s.item), {
          'incidentId': item.incidentId,
          'teamId': s.handover.teamId,
          'kind': EscalationKind.handoverRejection.code,
          'handoverItemId': item.id,
          'severityRank': s.item.severity.rank,
          'status': EscalationStatus.open.code,
          'reason': step.item.rejectReason,
          'openedBy': actor.uid,
          'decision': null,
          'decidedBy': null,
          'openedAt': serverNow,
          'closedAt': null,
        })
        ..notify(actor, {...judges, s.handover.fromUserId},
            NotificationType.itemRejected,
            title: 'Kalem reddedildi: ${item.incidentTitle}',
            route: Screens.decisions);
    });
  }

  /// Her ret turunun eskalasyonu ayrıdır; kurallar kimliği aynı yolla bulur.
  static String escalationId(HandoverItem item) =>
      '${item.id}_${item.correctionCount}';

  @override
  Future<void> decide(AppUser actor, HandoverItem item,
          HandoverDecision decision, String reason) =>
      _store.run((tx) async {
        final s = await _Situation.read(tx, item, withShifts: true);
        final step = HandoverPolicy.decide(
            actor: actor,
            handover: s.handover,
            item: s.item,
            decision: decision,
            reason: reason);
        final auditId = tx.audit(actor, AuditAction.itemDecided,
            targetType: 'handover_item',
            targetId: item.id,
            teamId: s.handover.teamId,
            reason: '${decision.code}: $reason');
        tx
          ..update(Col.items, item.id, {
            'status': step.item.status.code,
            'decision': decision.code,
            'decisionReason': step.item.decisionReason,
            'decidedBy': actor.uid,
            'settledBy': step.item.status.isFinal ? 'DECISION' : null,
            'correctionCount': step.item.correctionCount,
            'updatedAt': serverNow,
            'lastAuditId': auditId,
          })
          ..update(Col.escalations, escalationId(s.item), {
            'status': EscalationStatus.decided.code,
            'decision': decision.code,
            'decidedBy': actor.uid,
            'closedAt': serverNow,
          });
        if (step.newOwnerId != null) {
          _moveOwnership(tx, actor, s, step,
              auditId: auditId, reason: 'Devir kararı');
        }
        final sentBack = decision == HandoverDecision.sendBack;
        tx
          ..notify(actor, [s.handover.fromUserId],
              NotificationType.decisionMade,
              title: sentBack
                  ? 'Kalemi düzeltmen gerekiyor: ${item.incidentTitle}'
                  : 'Karar verildi: ${item.incidentTitle}',
              route: Screens.prepareHandover(s.handover.id))
          ..notify(actor, [s.handover.toUserId],
              NotificationType.decisionMade,
              title: 'Karar verildi: ${item.incidentTitle}',
              route: Screens.receiveHandover(s.handover.id));
      });

  /// IK-13, IK-21: olay, iki vardiya listesi ve kanıt zinciri birlikte değişir.
  void _moveOwnership(Tx tx, AppUser actor, _Situation s, HandoverStep step,
      {required String auditId, required String reason}) {
    final newOwner = step.newOwnerId!;
    final incident = s.incident;
    final toIncoming = newOwner == s.handover.toUserId;
    final from = s.from!;
    final to = s.to!;
    if (toIncoming && to.openIncidentIds.length >= Limits.maxOpenIncidents) {
      throw const RuleViolation(
          'SD-25', 'Gelen nöbetçinin üstünde 50 açık olay var.');
    }
    tx
      ..update(Col.handovers, s.handover.id,
          {'pendingItemIds': step.handover.pendingItemIds})
      ..update(Col.incidents, incident.id, {
        'ownerId': newOwner,
        'ownerShiftId': toIncoming ? to.id : null,
        'activeItemId': null,
        'handoverCount': incident.handoverCount + 1,
        'lastHandoverAt': serverNow,
        'lastAuditId': auditId,
      })
      ..update(Col.shifts, from.id, {
        'openIncidentIds': [
          for (final id in from.openIncidentIds)
            if (id != incident.id) id,
        ],
      })
      ..custody(
          EvidencePolicy.transfer(
              before: incident,
              newOwnerId: newOwner,
              actorId: actor.uid,
              reason: reason),
          id: auditId,
          incidentId: incident.id,
          teamId: incident.teamId)
      ..event(actor, IncidentEventType.ownerChanged,
          incidentId: incident.id,
          teamId: incident.teamId,
          text: reason,
          from: incident.ownerId,
          to: newOwner);
    if (toIncoming) {
      tx.update(Col.shifts, to.id, {
        'openIncidentIds': [...to.openIncidentIds, incident.id],
      });
    }
  }

  @override
  Future<void> changeIncoming(AppUser actor, String handoverId,
          AppUser newIncoming, String reason) =>
      _store.run((tx) async {
        final handover = await tx.read(Col.handovers, handoverId, toHandover);
        final from = await tx.read(Col.shifts, handover.fromShiftId, toShift);
        final to = await tx.read(Col.shifts, handover.toShiftId, toShift);
        final person = await tx.read(Col.users, newIncoming.uid, toUser);
        final result = HandoverPolicy.changeIncoming(
            actor: actor,
            handover: handover,
            fromShift: from,
            toShift: to,
            newIncoming: person,
            reason: reason);
        final auditId = tx.audit(actor, AuditAction.incomingChanged,
            targetType: 'handover',
            targetId: handoverId,
            teamId: handover.teamId,
            reason: reason);
        tx
          ..update(Col.handovers, handoverId, {
            'toUserId': result.handover.toUserId,
            'lastAuditId': auditId,
          })
          ..update(Col.shifts, to.id, {
            'ownerId': result.toShift.ownerId,
            'openIncidentIds': result.toShift.openIncidentIds,
          })
          ..notify(actor, [person.uid, handover.fromUserId],
              NotificationType.shiftAssigned,
              title: 'Gelen nöbetçi değişti: ${person.displayName}',
              route: Screens.handover(handoverId));
      });

  @override
  Future<void> complete(AppUser actor, String handoverId,
          {required bool confirmEmpty}) =>
      _store.run((tx) async {
        final handover = await tx.read(Col.handovers, handoverId, toHandover);
        final from = await tx.read(Col.shifts, handover.fromShiftId, toShift);
        final to = await tx.read(Col.shifts, handover.toShiftId, toShift);
        final done = HandoverPolicy.complete(
            actor: actor,
            handover: handover,
            fromShift: from,
            toShift: to,
            confirmEmpty: confirmEmpty);
        final auditId = tx.audit(actor, AuditAction.handoverCompleted,
            targetType: 'handover',
            targetId: handoverId,
            teamId: handover.teamId);
        tx
          ..update(Col.handovers, handoverId, {
            'status': done.handover.status.code,
            'emptyConfirmed': done.handover.emptyConfirmed,
            'completedAt': serverNow,
            'lastAuditId': auditId,
          })
          ..update(Col.shifts, from.id, {
            'status': done.fromShift.status.code,
            'closedAt': serverNow,
          })
          ..update(Col.shifts, to.id, {
            'status': done.toShift.status.code,
            'activatedAt': serverNow,
          })
          ..update(
              Col.teams, handover.teamId, {'currentShiftId': done.currentShiftId});
      });
}

/// Kalem işlemlerinde birlikte okunan güncel durum.
class _Situation {
  _Situation(
      this.handover, this.item, this.incident, this.from, this.to);

  final Handover handover;
  final HandoverItem item;
  final Incident incident;
  final Shift? from;
  final Shift? to;

  static Future<_Situation> read(Tx tx, HandoverItem stale,
      {bool withShifts = false}) async {
    final handover =
        await tx.read(Col.handovers, stale.handoverId, toHandover);
    return _Situation(
      handover,
      await tx.read(Col.items, stale.id, toItem),
      await tx.read(Col.incidents, stale.incidentId, toIncident),
      withShifts
          ? await tx.read(Col.shifts, handover.fromShiftId, toShift)
          : null,
      withShifts ? await tx.read(Col.shifts, handover.toShiftId, toShift) : null,
    );
  }
}
