// P-6.6 – Eskalasyonlar ve playbook'lar
import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/incident.dart';
import '../domain/models/playbook.dart';
import '../domain/models/records.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/escalation_policy.dart';
import '../domain/policies/playbook_policy.dart';
import '../domain/repositories/incident_repository.dart';
import 'mappers.dart';
import 'recipients.dart';
import 'store.dart';

class FirestoreEscalationRepository implements EscalationRepository {
  FirestoreEscalationRepository(this._store) : _recipients = Recipients(_store);

  final Store _store;
  final Recipients _recipients;

  @override
  Stream<List<Escalation>> watchOpen({String? teamId}) {
    var query = _store.db
        .collection(Col.escalations)
        .where('status', isEqualTo: EscalationStatus.open.code);
    if (teamId != null) query = query.where('teamId', isEqualTo: teamId);
    return _store
        .watchQuery(query.limit(60), toEscalation)
        .map((list) => list..sort(EscalationPolicy.byUrgency));
  }

  @override
  Future<void> open(AppUser actor, String incidentId, String reason) async {
    final seniors = await _recipients.seniors(actor.teamId!);
    final targets = seniors.isEmpty ? await _recipients.admins() : seniors;
    await _store.run((tx) async {
      final incident = await tx.read(Col.incidents, incidentId, toIncident);
      EscalationPolicy.checkOpen(
          actor: actor, incident: incident, reason: reason);
      tx
        ..create(Col.escalations, _store.newId(Col.escalations), {
          'incidentId': incidentId,
          'teamId': incident.teamId,
          'kind': EscalationKind.manual.code,
          'handoverItemId': null,
          'severityRank': incident.severity.rank,
          'status': EscalationStatus.open.code,
          'reason': reason.trim(),
          'openedBy': actor.uid,
          'decision': null,
          'decidedBy': null,
          'openedAt': serverNow,
          'closedAt': null,
        })
        ..notify(actor, targets, NotificationType.escalationOpened,
            title: 'Karar bekleniyor: ${incident.title}',
            route: Screens.decisions);
    });
  }

  @override
  Future<void> withdraw(AppUser actor, Escalation escalation) =>
      _store.run((tx) async {
        final current =
            await tx.read(Col.escalations, escalation.id, toEscalation);
        EscalationPolicy.checkWithdraw(actor: actor, escalation: current);
        tx.update(Col.escalations, escalation.id, {
          'status': EscalationStatus.withdrawn.code,
          'decision': null,
          'decidedBy': null,
          'closedAt': serverNow,
        });
      });

  @override
  Future<void> decide(AppUser actor, Escalation escalation, String decision) =>
      _store.run((tx) async {
        final current =
            await tx.read(Col.escalations, escalation.id, toEscalation);
        EscalationPolicy.checkDecide(
            actor: actor, escalation: current, decision: decision);
        tx
          ..update(Col.escalations, escalation.id, {
            'status': EscalationStatus.decided.code,
            'decision': decision.trim(),
            'decidedBy': actor.uid,
            'closedAt': serverNow,
          })
          ..notify(actor, [current.openedBy], NotificationType.decisionMade,
              title: 'Eskalasyonuna karar verildi',
              route: Screens.incident(current.incidentId));
      });
}

class FirestorePlaybookRepository implements PlaybookRepository {
  FirestorePlaybookRepository(this._store);

  final Store _store;

  @override
  Stream<List<Playbook>> watchPlaybooks() => _store.watchQuery(
      _store.db.collection(Col.playbooks).orderBy('name').limit(60),
      toPlaybook);

  @override
  Stream<List<PlaybookRun>> watchRuns(Incident incident) => _store.watchQuery(
      _store.db
          .collection(Col.runs)
          .where('teamId', isEqualTo: incident.teamId)
          .where('incidentId', isEqualTo: incident.id)
          .orderBy('startedAt', descending: true),
      toRun);

  @override
  Future<void> save(AppUser actor, Playbook playbook) =>
      _store.run((tx) async {
        final steps = [
          for (final s in playbook.steps)
            if (s.trim().isNotEmpty) s.trim(),
        ];
        PlaybookPolicy.checkTemplate(
            actor: actor, name: playbook.name, steps: steps);
        final fields = {
          'name': playbook.name.trim(),
          'description': playbook.description.trim(),
          'steps': steps,
          'archived': playbook.archived,
          'updatedBy': actor.uid,
          'updatedAt': serverNow,
        };
        if (playbook.id.isEmpty) {
          tx.create(Col.playbooks, _store.newId(Col.playbooks),
              {...fields, 'runCount': 0, 'lastRunId': null});
        } else {
          tx.update(Col.playbooks, playbook.id, fields);
        }
      });

  @override
  Future<void> setArchived(AppUser actor, Playbook playbook, bool archived) =>
      save(
          actor,
          Playbook(
              id: playbook.id,
              name: playbook.name,
              description: playbook.description,
              steps: playbook.steps,
              archived: archived));

  @override
  Future<void> delete(AppUser actor, Playbook playbook) =>
      _store.run((tx) async {
        final current = await tx.read(Col.playbooks, playbook.id, toPlaybook);
        PlaybookPolicy.checkDelete(actor: actor, playbook: current);
        tx.delete(Col.playbooks, playbook.id);
      });

  @override
  Future<void> start(AppUser actor, String incidentId, Playbook playbook) {
    final runId = _store.newId(Col.runs);
    return _store.run((tx) async {
      final incident = await tx.read(Col.incidents, incidentId, toIncident);
      final template = await tx.read(Col.playbooks, playbook.id, toPlaybook);
      final run = PlaybookPolicy.start(
          actor: actor, incident: incident, playbook: template, runId: runId);
      tx
        ..create(Col.runs, runId, {
          'incidentId': incidentId,
          'teamId': incident.teamId,
          'playbookId': template.id,
          'playbookName': run.playbookName,
          'steps': fromSteps(run.steps),
          'status': run.status.code,
          'abortReason': null,
          'startedBy': actor.uid,
          'startedAt': serverNow,
          'finishedAt': null,
        })
        ..update(Col.playbooks, template.id,
            {'runCount': template.runCount + 1, 'lastRunId': runId});
    });
  }

  @override
  Future<void> finishStep(AppUser actor, PlaybookRun run, int index,
          {String? skipReason}) =>
      _change(run, (incident, current) => PlaybookPolicy.finishStep(
            actor: actor,
            incident: incident,
            run: current,
            index: index,
            now: DateTime.now(),
            skipReason: skipReason,
          ));

  @override
  Future<void> abort(AppUser actor, PlaybookRun run, String reason) => _change(
      run,
      (incident, current) => PlaybookPolicy.abort(
          actor: actor, incident: incident, run: current, reason: reason));

  Future<void> _change(PlaybookRun run,
          PlaybookRun Function(Incident, PlaybookRun) change) =>
      _store.run((tx) async {
        final incident =
            await tx.read(Col.incidents, run.incidentId, toIncident);
        final next = change(incident, await tx.read(Col.runs, run.id, toRun));
        tx.update(Col.runs, run.id, {
          'steps': fromSteps(next.steps),
          'status': next.status.code,
          'abortReason': next.abortReason,
          if (next.status != RunStatus.running) 'finishedAt': serverNow,
        });
      });
}
