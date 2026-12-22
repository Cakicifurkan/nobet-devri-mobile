// P-4.4 – Eskalasyon kuralları (FR-60 – FR-63)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/incident.dart';
import '../models/records.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';
import 'incident_policy.dart';

abstract final class EscalationPolicy {
  static void checkOpen({
    required AppUser actor,
    required Incident incident,
    required String reason,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    _requireReason('FR-60', reason);
  }

  static void checkWithdraw({
    required AppUser actor,
    required Escalation escalation,
  }) {
    _requireOpen(escalation);
    if (!actor.isActive ||
        escalation.openedBy != actor.uid ||
        escalation.kind != EscalationKind.manual) {
      throw const RuleViolation(
          'FR-61', 'Eskalasyonu yalnızca açan kişi geri çekebilir.');
    }
  }

  static void checkDecide({
    required AppUser actor,
    required Escalation escalation,
    required String decision,
  }) {
    _requireOpen(escalation);
    if (!canDecide(actor, escalation)) {
      throw const RuleViolation('FR-63',
          'Kararı yalnızca kıdemli analist ya da yönetici verebilir.');
    }
    if (escalation.kind == EscalationKind.handoverRejection) {
      throw const RuleViolation(
          'IK-10', 'Reddedilen kalemde üç karardan birini seçmelisin.');
    }
    _requireReason('FR-63', decision);
  }

  static bool canDecide(AppUser actor, Escalation escalation) =>
      actor.isActive &&
      (actor.isAdmin ||
          (actor.isSenior && actor.teamId == escalation.teamId));

  /// FR-62: önce önem, sonra en uzun bekleyen.
  static int byUrgency(Escalation a, Escalation b) {
    final bySeverity = b.severityRank.compareTo(a.severityRank);
    return bySeverity != 0 ? bySeverity : a.openedAt.compareTo(b.openedAt);
  }

  static void _requireOpen(Escalation escalation) {
    if (escalation.status != EscalationStatus.open) {
      throw const RuleViolation('FR-63', 'Bu eskalasyon zaten kapandı.');
    }
  }

  static void _requireReason(String rule, String reason) {
    if (!Limits.reason.accepts(reason)) {
      throw RuleViolation(rule, Limits.reason.message);
    }
  }
}
