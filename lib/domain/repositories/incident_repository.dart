// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/evidence.dart';
import '../models/handover_note.dart';
import '../models/incident.dart';
import '../models/playbook.dart';
import '../models/records.dart';

class IncidentFilter {
  const IncidentFilter({
    this.teamId,
    this.status,
    this.severity,
    this.ownerId,
    this.query = '',
  });

  final String? teamId;
  final IncidentStatus? status;
  final Severity? severity;
  final String? ownerId;
  final String query;

  bool get isEmpty =>
      status == null &&
      severity == null &&
      ownerId == null &&
      query.trim().isEmpty;
}

abstract interface class IncidentRepository {
  Stream<List<Incident>> watchIncidents(IncidentFilter filter,
      {required int limit});
  Stream<Incident?> watchIncident(String id);
  Stream<List<IncidentEvent>> watchEvents(Incident incident,
      {required int limit});

  Future<String> open(AppUser actor,
      {required String title,
      required String description,
      required Severity severity});
  Future<void> editText(AppUser actor, String id, String title, String text);

  /// Olay devirdeyse taslak kalem de aynı işlemde güncellenir.
  Future<void> saveNote(AppUser actor, String id, HandoverNote note);
  Future<void> comment(AppUser actor, Incident incident, String text);
  Future<void> changeStatus(AppUser actor, String id, IncidentStatus next);
  Future<void> changeSeverity(
      AppUser actor, String id, Severity next, String reason);
  Future<void> close(AppUser actor, String id,
      {required IncidentOutcome outcome,
      required String rootCause,
      required String lessons,
      String? duplicateOfId});
  Future<void> reopen(AppUser actor, String id, String reason);
  Future<void> assign(
      AppUser actor, String id, String newOwnerId, String reason);

  Stream<List<Asset>> watchAssets(Incident incident);
  Future<void> saveAsset(AppUser actor, Incident incident, Asset asset);
  Future<void> deleteAsset(AppUser actor, Incident incident, Asset asset);

  Stream<List<Indicator>> watchIndicators(Incident incident);
  Future<void> addIndicator(
      AppUser actor, Incident incident, IndicatorType type, String value);
  Future<void> deleteIndicator(
      AppUser actor, Incident incident, Indicator indicator);

  /// FR-67: aynı değerin ekipte görüldüğü diğer olaylar.
  Future<List<Incident>> sightings(Incident incident, Indicator indicator);
}

abstract interface class EvidenceRepository {
  Stream<List<Evidence>> watchEvidence(Incident incident);
  Stream<List<CustodyEvent>> watchCustody(Incident incident);
  Future<void> add(AppUser actor, String incidentId, Evidence evidence);

  /// Özet eşleştiyse true.
  Future<bool> verify(AppUser actor, Evidence evidence, String computedHash);
  Future<void> voidEvidence(AppUser actor, Evidence evidence, String reason);
}

abstract interface class EscalationRepository {
  Stream<List<Escalation>> watchOpen({String? teamId});
  Future<void> open(AppUser actor, String incidentId, String reason);
  Future<void> withdraw(AppUser actor, Escalation escalation);
  Future<void> decide(AppUser actor, Escalation escalation, String decision);
}

abstract interface class PlaybookRepository {
  Stream<List<Playbook>> watchPlaybooks();
  Stream<List<PlaybookRun>> watchRuns(Incident incident);
  Future<void> save(AppUser actor, Playbook playbook);
  Future<void> setArchived(AppUser actor, Playbook playbook, bool archived);
  Future<void> delete(AppUser actor, Playbook playbook);
  Future<void> start(AppUser actor, String incidentId, Playbook playbook);
  Future<void> finishStep(AppUser actor, PlaybookRun run, int index,
      {String? skipReason});
  Future<void> abort(AppUser actor, PlaybookRun run, String reason);
}
