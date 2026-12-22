// P-4.4 – Playbook kuralları (IK-23)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/incident.dart';
import '../models/playbook.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';
import 'incident_policy.dart';

abstract final class PlaybookPolicy {
  static bool canManage(AppUser actor) =>
      actor.isActive && (actor.isAdmin || actor.isSenior);

  static void checkTemplate({
    required AppUser actor,
    required String name,
    required List<String> steps,
  }) {
    if (!canManage(actor)) {
      throw const RuleViolation('FR-69',
          'Playbook şablonunu kıdemli analist ya da yönetici düzenler.');
    }
    if (!Limits.playbookName.accepts(name)) {
      throw RuleViolation('FR-69', Limits.playbookName.message);
    }
    if (steps.isEmpty || steps.length > Limits.maxPlaybookSteps) {
      throw const RuleViolation(
          'FR-69', 'Playbook en az 1, en çok 30 adım içermeli.');
    }
    if (!steps.every(Limits.playbookStep.accepts)) {
      throw RuleViolation('FR-69', Limits.playbookStep.message);
    }
  }

  static void checkDelete({required AppUser actor, required Playbook playbook}) {
    if (!actor.isActive || !actor.isAdmin) {
      throw const RuleViolation(
          'FR-70', 'Şablonu yalnızca yönetici silebilir.');
    }
    if (playbook.runCount > 0) {
      throw const RuleViolation(
          'FR-70', 'Çalıştırılmış şablon silinemez, arşivlenebilir.');
    }
  }

  /// IK-23: adımlar kopyalanır; şablon değişse de çalıştırma değişmez.
  static PlaybookRun start({
    required AppUser actor,
    required Incident incident,
    required Playbook playbook,
    required String runId,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    if (playbook.archived) {
      throw const RuleViolation('FR-71', 'Arşivlenmiş playbook başlatılamaz.');
    }
    return PlaybookRun(
      id: runId,
      incidentId: incident.id,
      playbookId: playbook.id,
      playbookName: playbook.name,
      steps: [for (final text in playbook.steps) RunStep(text: text)],
      status: RunStatus.running,
    );
  }

  static PlaybookRun finishStep({
    required AppUser actor,
    required Incident incident,
    required PlaybookRun run,
    required int index,
    required DateTime now,
    String? skipReason,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    _requireRunning(run);
    if (run.steps[index].state != StepState.todo) {
      throw const RuleViolation('FR-73', 'Bu adım zaten sonuçlandı.');
    }
    final skipped = skipReason != null;
    if (skipped && !Limits.reason.accepts(skipReason)) {
      throw RuleViolation('FR-73', Limits.reason.message);
    }
    final steps = [...run.steps];
    steps[index] = RunStep(
      text: steps[index].text,
      state: skipped ? StepState.skipped : StepState.done,
      note: skipReason?.trim() ?? '',
      by: actor.uid,
      at: now,
    );
    final finished = steps.every((s) => s.state != StepState.todo);
    return run.copyWith(
      steps: steps,
      status: finished ? RunStatus.completed : RunStatus.running,
    );
  }

  static PlaybookRun abort({
    required AppUser actor,
    required Incident incident,
    required PlaybookRun run,
    required String reason,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    _requireRunning(run);
    if (!Limits.reason.accepts(reason)) {
      throw RuleViolation('FR-74', Limits.reason.message);
    }
    return run.copyWith(status: RunStatus.aborted, abortReason: reason.trim());
  }

  static void _requireRunning(PlaybookRun run) {
    if (run.status != RunStatus.running) {
      throw const RuleViolation(
          'IK-23', 'Bitmiş ya da iptal edilmiş çalıştırma değiştirilemez.');
    }
  }
}
