// P-4.3 – Olay kuralları (IK-03, IK-17 – IK-20)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/incident.dart';
import '../models/shift.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';

abstract final class IncidentPolicy {
  /// docs/02 bölüm 2.4. Kapatma ve yeniden açma ayrı işlemlerdir.
  static const transitions = {
    IncidentStatus.open: {IncidentStatus.investigating, IncidentStatus.resolved},
    IncidentStatus.investigating: {
      IncidentStatus.contained,
      IncidentStatus.resolved,
    },
    IncidentStatus.contained: {IncidentStatus.resolved},
    IncidentStatus.resolved: {IncidentStatus.investigating},
    IncidentStatus.closed: <IncidentStatus>{},
  };

  /// Sorumluya bağlı bütün yazma işlemlerinin ortak koşulu.
  static void requireOwner(AppUser actor, Incident incident) {
    if (!actor.isActive || incident.ownerId != actor.uid) {
      throw const RuleViolation(
          'IK-03', 'Bu işlemi yalnızca olayın sorumlusu yapabilir.');
    }
    if (!incident.status.isOpen) {
      throw const RuleViolation('IK-17', 'Kapalı olay değiştirilemez.');
    }
  }

  static void checkOpen({
    required AppUser actor,
    required Shift? currentShift,
    required String title,
    required String description,
  }) {
    if (!actor.isActive ||
        currentShift == null ||
        !currentShift.isCurrent ||
        currentShift.ownerId != actor.uid) {
      throw const RuleViolation('IK-03',
          'Olayı yalnızca yürürlükteki vardiyanın nöbetçisi açabilir.');
    }
    if (currentShift.openIncidentIds.length >= Limits.maxOpenIncidents) {
      throw const RuleViolation(
          'SD-25', 'Üst sınıra ulaştın. Eskalasyon aç.');
    }
    checkText(title: title, description: description);
  }

  static void checkText({required String title, required String description}) {
    if (!Limits.title.accepts(title)) {
      throw RuleViolation('FR-43', Limits.title.message);
    }
    if (!Limits.description.accepts(description)) {
      throw RuleViolation('FR-43', Limits.description.message);
    }
  }

  static Incident changeStatus({
    required AppUser actor,
    required Incident incident,
    required IncidentStatus next,
  }) {
    requireOwner(actor, incident);
    if (!transitions[incident.status]!.contains(next)) {
      throw const RuleViolation(
          'FR-45', 'Olay bu durumdan seçtiğin duruma geçemez.');
    }
    return incident.copyWith(status: next);
  }

  static bool isLowering(Incident incident, Severity next) =>
      next.rank < incident.severity.rank;

  static Incident changeSeverity({
    required AppUser actor,
    required Incident incident,
    required Severity next,
    required String reason,
  }) {
    if (!actor.isActive || !incident.status.isOpen) {
      throw const RuleViolation('IK-17', 'Kapalı olay değiştirilemez.');
    }
    if (next == incident.severity) {
      throw const RuleViolation('IK-19', 'Olay zaten bu önemde.');
    }
    if (isLowering(incident, next)) {
      if (!_isSeniorOf(actor, incident)) {
        throw const RuleViolation(
            'IK-19', 'Önemi yalnızca kıdemli analist düşürebilir.');
      }
    } else if (incident.ownerId != actor.uid) {
      throw const RuleViolation(
          'IK-19', 'Önemi yalnızca olayın sorumlusu yükseltebilir.');
    }
    _requireReason('IK-19', reason);
    return incident.copyWith(severity: next);
  }

  static Incident close({
    required AppUser actor,
    required Incident incident,
    required IncidentOutcome outcome,
    required String rootCause,
    required String lessons,
    Incident? duplicateOf,
  }) {
    if (!_isSeniorOf(actor, incident) && !(actor.isActive && actor.isAdmin)) {
      throw const RuleViolation('IK-17',
          'Olayı yalnızca kıdemli analist ya da yönetici kapatabilir.');
    }
    if (incident.status != IncidentStatus.resolved) {
      throw const RuleViolation(
          'IK-17', 'Önce olayın "Çözüldü" durumuna alınması gerekiyor.');
    }
    if (incident.severity == Severity.critical &&
        incident.ownerId == actor.uid) {
      throw const RuleViolation('IK-18',
          'Kritik olayı kendi sorumlusu kapatamaz. Başka bir yetkili kapatmalı.');
    }
    if (!Limits.rootCause.accepts(rootCause)) {
      throw RuleViolation('IK-17', Limits.rootCause.message);
    }
    if (!Limits.lessons.accepts(lessons)) {
      throw RuleViolation('IK-17', Limits.lessons.message);
    }
    if (outcome == IncidentOutcome.duplicate) {
      if (duplicateOf == null ||
          duplicateOf.teamId != incident.teamId ||
          !canBeOriginal(of: incident, candidate: duplicateOf)) {
        throw const RuleViolation('SD-24',
            'Asıl olayı seç. Tekrar olarak kapatılmış bir olay seçilemez.');
      }
    }
    return incident.copyWith(
      status: IncidentStatus.closed,
      outcome: outcome,
      rootCause: rootCause.trim(),
      lessons: lessons.trim(),
      duplicateOfId:
          outcome == IncidentOutcome.duplicate ? duplicateOf!.id : null,
      closedBy: actor.uid,
    );
  }

  static bool canBeOriginal({
    required Incident of,
    required Incident candidate,
  }) =>
      candidate.id != of.id && candidate.outcome != IncidentOutcome.duplicate;

  /// SD-23: yeniden açılan olay, onu açan kıdemli analistin olur.
  static Incident reopen({
    required AppUser actor,
    required Incident incident,
    required String reason,
  }) {
    if (!_isSeniorOf(actor, incident)) {
      throw const RuleViolation('SD-23',
          'Kapalı olayı yalnızca kıdemli analist yeniden açabilir.');
    }
    if (incident.status.isOpen) {
      throw const RuleViolation('SD-23', 'Olay zaten açık.');
    }
    _requireReason('SD-23', reason);
    return incident.copyWith(
        status: IncidentStatus.investigating, ownerId: actor.uid);
  }

  /// IK-20: kendi üstüne al ya da yürürlükteki nöbetçiye ata.
  static Incident assign({
    required AppUser actor,
    required Incident incident,
    required Shift? currentShift,
    required String newOwnerId,
    required String reason,
  }) {
    if (!_isSeniorOf(actor, incident)) {
      throw const RuleViolation(
          'IK-20', 'Olayı yalnızca ekibin kıdemli analisti atayabilir.');
    }
    if (!incident.status.isOpen) {
      throw const RuleViolation('IK-20', 'Kapalı olay atanamaz.');
    }
    if (incident.activeItemId != null) {
      throw const RuleViolation('IK-20',
          'Olay şu an devrediliyor. Karar, devir kalemi üzerinden verilir.');
    }
    if (newOwnerId == incident.ownerId) {
      throw const RuleViolation('IK-20', 'Olay zaten bu kişide.');
    }
    final onDuty = currentShift != null &&
        currentShift.teamId == incident.teamId &&
        currentShift.status == ShiftStatus.active &&
        currentShift.ownerId == newOwnerId;
    if (newOwnerId != actor.uid && !onDuty) {
      throw const RuleViolation('IK-20',
          'Olay yalnızca sana ya da yürürlükteki nöbetçiye atanabilir.');
    }
    if (onDuty &&
        currentShift.openIncidentIds.length >= Limits.maxOpenIncidents) {
      throw const RuleViolation(
          'SD-25', 'Nöbetçinin üstünde 50 açık olay var. Kendine al.');
    }
    _requireReason('IK-20', reason);
    return incident.copyWith(ownerId: newOwnerId);
  }

  static bool _isSeniorOf(AppUser actor, Incident incident) =>
      actor.isActive && actor.isSenior && actor.teamId == incident.teamId;

  static void _requireReason(String rule, String reason) {
    if (!Limits.reason.accepts(reason)) {
      throw RuleViolation(rule, Limits.reason.message);
    }
  }
}
