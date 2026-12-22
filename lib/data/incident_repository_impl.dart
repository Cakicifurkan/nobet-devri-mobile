// P-6.6 – Olaylar, varlıklar ve IOC
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/handover.dart';
import '../domain/models/handover_item.dart';
import '../domain/models/handover_note.dart';
import '../domain/models/incident.dart';
import '../domain/models/shift.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/evidence_policy.dart';
import '../domain/policies/handover_policy.dart';
import '../domain/policies/incident_policy.dart';
import '../domain/repositories/incident_repository.dart';
import '../domain/rule_violation.dart';
import '../domain/validation/indicator_parser.dart';
import '../domain/validation/limits.dart';
import '../domain/validation/search_text.dart';
import 'handover_repository_impl.dart';
import 'mappers.dart';
import 'store.dart';

class FirestoreIncidentRepository implements IncidentRepository {
  FirestoreIncidentRepository(this._store);

  final Store _store;

  CollectionReference<Json> _col(String name) => _store.db.collection(name);

  Query<Json> _of(String col, Incident incident) => _col(col)
      .where('teamId', isEqualTo: incident.teamId)
      .where('incidentId', isEqualTo: incident.id);

  // ---------------------------------------------------------------- Okuma

  @override
  Stream<List<Incident>> watchIncidents(IncidentFilter filter,
      {required int limit}) {
    Query<Json> query = _col(Col.incidents);
    if (filter.teamId != null) {
      query = query.where('teamId', isEqualTo: filter.teamId);
    }
    final token = SearchText.queryToken(filter.query);
    if (token != null) {
      query = query.where('titleSearch', arrayContains: token);
    } else {
      if (filter.status != null) {
        query = query.where('status', isEqualTo: filter.status!.code);
      }
      if (filter.severity != null) {
        query = query.where('severity', isEqualTo: filter.severity!.code);
      }
      if (filter.ownerId != null) {
        query = query.where('ownerId', isEqualTo: filter.ownerId);
      }
    }
    final stream = _store.watchQuery(
        query.orderBy('lastActivityAt', descending: true).limit(limit),
        toIncident);
    if (token == null) return stream;
    // Arama tek parçayla yapılır; kalan kelimeler ve süzgeçler burada uygulanır.
    return stream.map((list) => [
          for (final i in list)
            if (SearchText.matches(filter.query, i.title, i.code) &&
                (filter.status == null || i.status == filter.status) &&
                (filter.severity == null || i.severity == filter.severity) &&
                (filter.ownerId == null || i.ownerId == filter.ownerId))
              i,
        ]);
  }

  @override
  Stream<Incident?> watchIncident(String id) =>
      _store.watchDoc(Col.incidents, id, toIncident);

  @override
  Stream<List<IncidentEvent>> watchEvents(Incident incident,
          {required int limit}) =>
      _store.watchQuery(
          _of(Col.events, incident)
              .orderBy('at', descending: true)
              .limit(limit),
          toEvent);

  // ---------------------------------------------------------------- Yazma

  /// Belirsiz okunan 0/O ve 1/I kullanılmaz; numara telefonda söylenebilir.
  static const _codeLetters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String newCode([Random? random]) {
    final r = random ?? Random.secure();
    return 'OLY-${List.generate(6, (_) => _codeLetters[r.nextInt(_codeLetters.length)]).join()}';
  }

  @override
  Future<String> open(AppUser actor,
      {required String title,
      required String description,
      required Severity severity}) async {
    final id = _store.newId(Col.incidents);
    final code = newCode();
    final teamId = actor.teamId;
    if (teamId == null) {
      throw const RuleViolation('IK-03',
          'Olayı yalnızca yürürlükteki vardiyanın nöbetçisi açabilir.');
    }
    await _store.run((tx) async {
      final team = await tx.read(Col.teams, teamId, toTeam);
      final shift = team.currentShiftId == null
          ? null
          : await tx.read(Col.shifts, team.currentShiftId!, toShift);
      IncidentPolicy.checkOpen(
          actor: actor,
          currentShift: shift,
          title: title,
          description: description);
      final incident = Incident(
        id: id,
        teamId: teamId,
        title: title.trim(),
        severity: severity,
        status: IncidentStatus.open,
        ownerId: actor.uid,
      );

      // SD-02: devir sürüyorsa olay aynı işlemde taslak kalem olur.
      HandoverStep? step;
      if (shift!.status == ShiftStatus.handingOver) {
        final handover =
            await tx.read(Col.handovers, shift.handoverId!, toHandover);
        step = HandoverPolicy.addIncident(
            actor: actor, handover: handover, incident: incident);
      }

      tx
        ..create(Col.incidents, id, {
          'code': code,
          'teamId': teamId,
          'title': incident.title,
          'description': description.trim(),
          'titleSearch': SearchText.prefixes(incident.title, code),
          'severity': severity.code,
          'severityRank': severity.rank,
          'status': incident.status.code,
          'ownerId': actor.uid,
          'ownerShiftId': shift.id,
          'activeItemId': step?.item.id,
          'note': fromNote(HandoverNote.empty),
          'noteUpdatedAt': null,
          'lastActivityAt': serverNow,
          'handoverCount': 0,
          'lastHandoverAt': null,
          'evidenceCount': 0,
          'indicatorCount': 0,
          'assetCount': 0,
          'outcome': null,
          'rootCause': null,
          'lessons': null,
          'duplicateOfId': null,
          'openedAt': serverNow,
          'closedAt': null,
          'openedBy': actor.uid,
          'closedBy': null,
          'lastAuditId': null,
        })
        ..update(Col.shifts, shift.id, {
          'openIncidentIds': [...shift.openIncidentIds, id],
        })
        ..event(actor, IncidentEventType.opened,
            incidentId: id, teamId: teamId, to: severity.code);
      if (step != null) {
        tx
          ..create(Col.items, step.item.id, fromNewItem(step.item, teamId))
          ..update(Col.handovers, step.handover.id, {
            'pendingItemIds': step.handover.pendingItemIds,
            'itemCount': step.handover.itemCount,
          });
      }
    });
    return id;
  }

  @override
  Future<void> editText(AppUser actor, String id, String title, String text) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        IncidentPolicy.requireOwner(actor, incident);
        IncidentPolicy.checkText(title: title, description: text);
        tx.update(Col.incidents, id, {
          'title': title.trim(),
          'description': text.trim(),
          'titleSearch': SearchText.prefixes(title, incident.code),
          'lastActivityAt': serverNow,
        });
      });

  @override
  Future<void> saveNote(AppUser actor, String id, HandoverNote note) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        IncidentPolicy.requireOwner(actor, incident);
        final (handover, item) = await _activeItem(tx, incident);
        if (note.summary.trim().length > Limits.summary.max ||
            note.nextStep.trim().length > Limits.nextStep.max ||
            note.riskAndCondition.trim().length > Limits.riskAndCondition.max) {
          throw const RuleViolation('FR-25', 'Not alanlarından biri çok uzun.');
        }
        if (handover != null && item!.status == HandoverItemStatus.draft) {
          final edited = HandoverPolicy.editItem(
              actor: actor, handover: handover, item: item, note: note);
          tx.update(Col.items, item.id, {
            ...fromNote(edited.note),
            'updatedAt': serverNow,
          });
        }
        tx.update(Col.incidents, id, {
          'note': fromNote(note),
          'noteUpdatedAt': serverNow,
        });
      });

  Future<(Handover?, HandoverItem?)> _activeItem(
      Tx tx, Incident incident) async {
    final itemId = incident.activeItemId;
    if (itemId == null) return (null, null);
    final item = await tx.read(Col.items, itemId, toItem);
    final handover =
        await tx.read(Col.handovers, item.handoverId, toHandover);
    return (handover, item);
  }

  @override
  Future<void> comment(AppUser actor, Incident incident, String text) =>
      _store.run((tx) async {
        if (!Limits.comment.accepts(text)) {
          throw RuleViolation('FR-50', Limits.comment.message);
        }
        if (!actor.standsWatch) {
          throw const RuleViolation('FR-50', 'Yorumu yalnızca ekip yazabilir.');
        }
        tx
          ..update(Col.incidents, incident.id, {'lastActivityAt': serverNow})
          ..event(actor, IncidentEventType.comment,
              incidentId: incident.id, teamId: incident.teamId, text: text);
      });

  @override
  Future<void> changeStatus(AppUser actor, String id, IncidentStatus next) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        final changed = IncidentPolicy.changeStatus(
            actor: actor, incident: incident, next: next);
        tx
          ..update(Col.incidents, id, {
            'status': changed.status.code,
            'lastActivityAt': serverNow,
          })
          ..event(actor, IncidentEventType.statusChanged,
              incidentId: id,
              teamId: incident.teamId,
              from: incident.status.code,
              to: next.code);
      });

  @override
  Future<void> changeSeverity(
          AppUser actor, String id, Severity next, String reason) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        final (_, item) = await _activeItem(tx, incident);
        IncidentPolicy.changeSeverity(
            actor: actor, incident: incident, next: next, reason: reason);
        final lowering = IncidentPolicy.isLowering(incident, next);
        final auditId = lowering
            ? tx.audit(actor, AuditAction.severityLowered,
                targetType: 'incident',
                targetId: id,
                teamId: incident.teamId,
                reason: '${incident.severity.code} -> ${next.code}: $reason')
            : null;
        tx
          ..update(Col.incidents, id, {
            'severity': next.code,
            'severityRank': next.rank,
            'lastActivityAt': serverNow,
            if (auditId != null) 'lastAuditId': auditId,
          })
          ..event(actor, IncidentEventType.severityChanged,
              incidentId: id,
              teamId: incident.teamId,
              text: reason,
              from: incident.severity.code,
              to: next.code);
        if (item != null) {
          final synced = HandoverPolicy.syncSeverity(item, next);
          tx.update(Col.items, item.id, {
            'severity': synced.severity.code,
            'status': synced.status.code,
            'updatedAt': serverNow,
          });
        }
      });

  @override
  Future<void> close(AppUser actor, String id,
          {required IncidentOutcome outcome,
          required String rootCause,
          required String lessons,
          String? duplicateOfId}) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        final original = duplicateOfId == null
            ? null
            : await tx.read(Col.incidents, duplicateOfId, toIncident);
        final shift = await _listShift(tx, incident);
        final (handover, item) = await _activeItem(tx, incident);
        final closed = IncidentPolicy.close(
            actor: actor,
            incident: incident,
            outcome: outcome,
            rootCause: rootCause,
            lessons: lessons,
            duplicateOf: original);
        final auditId = tx.audit(actor, AuditAction.incidentClosed,
            targetType: 'incident',
            targetId: id,
            teamId: incident.teamId,
            reason: closed.rootCause!);
        tx
          ..update(Col.incidents, id, {
            'status': closed.status.code,
            'outcome': outcome.code,
            'rootCause': closed.rootCause,
            'lessons': closed.lessons,
            'duplicateOfId': closed.duplicateOfId,
            'closedAt': serverNow,
            'closedBy': actor.uid,
            'ownerShiftId': null,
            'activeItemId': null,
            'lastActivityAt': serverNow,
            'lastAuditId': auditId,
          })
          ..event(actor, IncidentEventType.closed,
              incidentId: id, teamId: incident.teamId, to: outcome.code);
        _unlist(tx, shift, id);
        if (handover != null) {
          // SD-03
          final step = HandoverPolicy.settleClosedIncident(
              handover: handover, item: item!, incident: closed);
          tx
            ..update(Col.items, item.id, {
              'status': step.item.status.code,
              'settledBy': 'INCIDENT_CLOSED',
              'updatedAt': serverNow,
            })
            ..update(Col.handovers, handover.id,
                {'pendingItemIds': step.handover.pendingItemIds});
          if (item.status == HandoverItemStatus.rejected) {
            tx.update(Col.escalations,
                FirestoreHandoverRepository.escalationId(item), {
              'status': EscalationStatus.decided.code,
              'decision': 'Olay kapandı.',
              'decidedBy': actor.uid,
              'closedAt': serverNow,
            });
          }
        }
      });

  /// Olayı hâlâ listesinde tutan vardiya; yoksa null.
  Future<Shift?> _listShift(Tx tx, Incident incident) async {
    final id = incident.ownerShiftId;
    if (id == null) return null;
    final shift = await tx.read(Col.shifts, id, toShift);
    return shift.openIncidentIds.contains(incident.id) ? shift : null;
  }

  void _unlist(Tx tx, Shift? shift, String incidentId) {
    if (shift == null) return;
    tx.update(Col.shifts, shift.id, {
      'openIncidentIds': [
        for (final id in shift.openIncidentIds)
          if (id != incidentId) id,
      ],
    });
  }

  @override
  Future<void> reopen(AppUser actor, String id, String reason) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        final duty = await _dutyShift(tx, incident.teamId, actor.uid);
        final reopened = IncidentPolicy.reopen(
            actor: actor, incident: incident, reason: reason);
        final auditId = tx.audit(actor, AuditAction.incidentReopened,
            targetType: 'incident',
            targetId: id,
            teamId: incident.teamId,
            reason: reason);
        tx
          ..update(Col.incidents, id, {
            'status': reopened.status.code,
            'ownerId': actor.uid,
            'ownerShiftId': duty?.id,
            'outcome': null,
            'rootCause': null,
            'lessons': null,
            'duplicateOfId': null,
            'closedAt': null,
            'closedBy': null,
            'lastActivityAt': serverNow,
            'lastAuditId': auditId,
          })
          ..event(actor, IncidentEventType.reopened,
              incidentId: id, teamId: incident.teamId, text: reason);
        _enlist(tx, duty, id);
        if (incident.ownerId != actor.uid) {
          _transferCustody(tx, actor, incident, actor.uid, auditId, reason);
        }
      });

  /// Kişi o an yürürlükteki nöbetçiyse vardiyası; değilse null.
  Future<Shift?> _dutyShift(Tx tx, String teamId, String uid) async {
    final team = await tx.read(Col.teams, teamId, toTeam);
    if (team.currentShiftId == null) return null;
    final shift = await tx.read(Col.shifts, team.currentShiftId!, toShift);
    return shift.ownerId == uid ? shift : null;
  }

  void _enlist(Tx tx, Shift? shift, String incidentId) {
    if (shift == null) return;
    tx.update(Col.shifts, shift.id, {
      'openIncidentIds': [...shift.openIncidentIds, incidentId],
    });
  }

  void _transferCustody(Tx tx, AppUser actor, Incident before,
          String newOwnerId, String auditId, String reason) =>
      tx.custody(
          EvidencePolicy.transfer(
              before: before,
              newOwnerId: newOwnerId,
              actorId: actor.uid,
              reason: reason.trim()),
          id: auditId,
          incidentId: before.id,
          teamId: before.teamId);

  @override
  Future<void> assign(
          AppUser actor, String id, String newOwnerId, String reason) =>
      _store.run((tx) async {
        final incident = await tx.read(Col.incidents, id, toIncident);
        final from = await _listShift(tx, incident);
        final duty = await _dutyShift(tx, incident.teamId, newOwnerId);
        IncidentPolicy.assign(
            actor: actor,
            incident: incident,
            currentShift: duty,
            newOwnerId: newOwnerId,
            reason: reason);
        final auditId = tx.audit(actor, AuditAction.incidentAssigned,
            targetType: 'incident',
            targetId: id,
            teamId: incident.teamId,
            reason: reason);
        tx
          ..update(Col.incidents, id, {
            'ownerId': newOwnerId,
            'ownerShiftId': duty?.id,
            'lastActivityAt': serverNow,
            'lastAuditId': auditId,
          })
          ..event(actor, IncidentEventType.ownerChanged,
              incidentId: id,
              teamId: incident.teamId,
              text: reason,
              from: incident.ownerId,
              to: newOwnerId)
          ..notify(actor, [newOwnerId, incident.ownerId],
              NotificationType.incidentAssigned,
              title: 'Olayın sorumlusu değişti: ${incident.title}',
              route: Screens.incident(id));
        _unlist(tx, from, id);
        _enlist(tx, duty, id);
        _transferCustody(tx, actor, incident, newOwnerId, auditId, reason);
      });

  // --------------------------------------------------------- Varlık ve IOC

  @override
  Stream<List<Asset>> watchAssets(Incident incident) =>
      _store.watchQuery(_of(Col.assets, incident), toAsset);

  @override
  Future<void> saveAsset(AppUser actor, Incident incident, Asset asset) =>
      _store.run((tx) async {
        final current = await tx.read(Col.incidents, incident.id, toIncident);
        IncidentPolicy.requireOwner(actor, current);
        if (!Limits.assetName.accepts(asset.name)) {
          throw RuleViolation('FR-64', Limits.assetName.message);
        }
        final fields = {
          'name': asset.name.trim(),
          'type': asset.type.code,
          'criticality': asset.criticality.code,
        };
        if (asset.id.isNotEmpty) {
          tx.update(Col.assets, asset.id, fields);
          return;
        }
        if (current.assetCount >= Limits.maxAssets) {
          throw const RuleViolation(
              'FR-64', 'Bir olaya en çok 50 varlık eklenebilir.');
        }
        tx.create(Col.assets, _store.newId(Col.assets), {
          'incidentId': incident.id,
          'teamId': incident.teamId,
          ...fields,
          'addedBy': actor.uid,
          'createdAt': serverNow,
        });
        _count(tx, incident.id, 'assetCount', current.assetCount + 1);
      });

  @override
  Future<void> deleteAsset(AppUser actor, Incident incident, Asset asset) =>
      _store.run((tx) async {
        final current = await tx.read(Col.incidents, incident.id, toIncident);
        IncidentPolicy.requireOwner(actor, current);
        tx.delete(Col.assets, asset.id);
        _count(tx, incident.id, 'assetCount', current.assetCount - 1);
      });

  void _count(Tx tx, String incidentId, String field, int value) =>
      tx.update(Col.incidents, incidentId,
          {field: value, 'lastActivityAt': serverNow});

  @override
  Stream<List<Indicator>> watchIndicators(Incident incident) =>
      _store.watchQuery(_of(Col.indicators, incident), toIndicator);

  @override
  Future<void> addIndicator(AppUser actor, Incident incident,
      IndicatorType type, String value) async {
    final parsed = IndicatorParser.parse(type, value);
    final existing =
        await _store.fetch(_of(Col.indicators, incident), toIndicator);
    if (existing.any((i) => i.type == type && i.value == parsed)) {
      throw const RuleViolation('FR-66', 'Bu gösterge olayda zaten var.');
    }
    await _store.run((tx) async {
      final current = await tx.read(Col.incidents, incident.id, toIncident);
      IncidentPolicy.requireOwner(actor, current);
      if (current.indicatorCount >= Limits.maxIndicators) {
        throw const RuleViolation(
            'FR-65', 'Bir olaya en çok 100 gösterge eklenebilir.');
      }
      tx.create(Col.indicators, _store.newId(Col.indicators), {
        'incidentId': incident.id,
        'teamId': incident.teamId,
        'type': type.code,
        'value': parsed,
        'addedBy': actor.uid,
        'createdAt': serverNow,
      });
      _count(tx, incident.id, 'indicatorCount', current.indicatorCount + 1);
    });
  }

  @override
  Future<void> deleteIndicator(
          AppUser actor, Incident incident, Indicator indicator) =>
      _store.run((tx) async {
        final current = await tx.read(Col.incidents, incident.id, toIncident);
        IncidentPolicy.requireOwner(actor, current);
        tx.delete(Col.indicators, indicator.id);
        _count(tx, incident.id, 'indicatorCount', current.indicatorCount - 1);
      });

  @override
  Future<List<Incident>> sightings(
      Incident incident, Indicator indicator) async {
    final same = await _store.fetch(
        _col(Col.indicators)
            .where('teamId', isEqualTo: incident.teamId)
            .where('type', isEqualTo: indicator.type.code)
            .where('value', isEqualTo: indicator.value)
            .limit(20),
        toIndicator);
    final ids = same.map((i) => i.incidentId).toSet()..remove(incident.id);
    if (ids.isEmpty) return const [];
    return _store.run((tx) async => [
          for (final id in ids) await tx.read(Col.incidents, id, toIncident),
        ]);
  }
}
