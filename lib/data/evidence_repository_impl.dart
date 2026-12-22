// P-6.6 – Kanıt ve zinciri
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/evidence.dart';
import '../domain/models/incident.dart';
import '../domain/policies/evidence_policy.dart';
import '../domain/repositories/incident_repository.dart';
import 'mappers.dart';
import 'store.dart';

class FirestoreEvidenceRepository implements EvidenceRepository {
  FirestoreEvidenceRepository(this._store);

  final Store _store;

  Query<Json> _of(String col, Incident incident) => _store.db
      .collection(col)
      .where('teamId', isEqualTo: incident.teamId)
      .where('incidentId', isEqualTo: incident.id);

  @override
  Stream<List<Evidence>> watchEvidence(Incident incident) => _store.watchQuery(
      _of(Col.evidence, incident).orderBy('createdAt'), toEvidence);

  @override
  Stream<List<CustodyEvent>> watchCustody(Incident incident) => _store
      .watchQuery(_of(Col.custody, incident).orderBy('at'), toCustody);

  @override
  Future<void> add(AppUser actor, String incidentId, Evidence evidence) {
    final id = _store.newId(Col.evidence);
    return _store.run((tx) async {
      final incident = await tx.read(Col.incidents, incidentId, toIncident);
      final record = Evidence(
        id: id,
        incidentId: incidentId,
        name: evidence.name.trim(),
        type: evidence.type,
        sha256: EvidencePolicy.normalizeHash(evidence.sha256),
        sourceLocation: evidence.sourceLocation.trim(),
        description: evidence.description.trim(),
        collectedAt: evidence.collectedAt,
        collectedBy: actor.uid,
      );
      final link = EvidencePolicy.add(
          actor: actor,
          incident: incident,
          evidence: record,
          now: DateTime.now());
      tx
        ..create(Col.evidence, id, {
          'incidentId': incidentId,
          'teamId': incident.teamId,
          'name': record.name,
          'type': record.type.code,
          'sha256': record.sha256,
          'sourceLocation': record.sourceLocation,
          'description': record.description,
          'collectedAt': Timestamp.fromDate(record.collectedAt),
          'collectedBy': actor.uid,
          'voided': false,
          'voidReason': null,
          'voidedBy': null,
          'createdAt': serverNow,
          'lastAuditId': null,
        })
        ..update(Col.incidents, incidentId, {
          'evidenceCount': incident.evidenceCount + 1,
          'lastActivityAt': serverNow,
        })
        ..custody(link, incidentId: incidentId, teamId: incident.teamId)
        ..event(actor, IncidentEventType.evidenceAdded,
            incidentId: incidentId, teamId: incident.teamId, text: record.name);
    });
  }

  @override
  Future<bool> verify(AppUser actor, Evidence evidence, String computedHash) =>
      _store.run((tx) async {
        final (incident, current) = await _read(tx, evidence);
        final link = EvidencePolicy.verify(
            actor: actor,
            incident: incident,
            evidence: current,
            computedHash: computedHash);
        tx.custody(link, incidentId: incident.id, teamId: incident.teamId);
        return link.type == CustodyType.hashVerified;
      });

  @override
  Future<void> voidEvidence(AppUser actor, Evidence evidence, String reason) =>
      _store.run((tx) async {
        final (incident, current) = await _read(tx, evidence);
        final link = EvidencePolicy.voidEvidence(
            actor: actor,
            incident: incident,
            evidence: current,
            reason: reason);
        final auditId = tx.audit(actor, AuditAction.evidenceVoided,
            targetType: 'evidence',
            targetId: evidence.id,
            teamId: incident.teamId,
            reason: reason);
        tx
          ..update(Col.evidence, evidence.id, {
            'voided': true,
            'voidReason': reason.trim(),
            'voidedBy': actor.uid,
            'lastAuditId': auditId,
          })
          ..update(Col.incidents, incident.id, {'lastActivityAt': serverNow})
          ..custody(link,
              id: auditId, incidentId: incident.id, teamId: incident.teamId)
          ..event(actor, IncidentEventType.evidenceVoided,
              incidentId: incident.id,
              teamId: incident.teamId,
              text: '${current.name}: ${reason.trim()}');
      });

  Future<(Incident, Evidence)> _read(Tx tx, Evidence stale) async => (
        await tx.read(Col.incidents, stale.incidentId, toIncident),
        await tx.read(Col.evidence, stale.id, toEvidence),
      );
}
