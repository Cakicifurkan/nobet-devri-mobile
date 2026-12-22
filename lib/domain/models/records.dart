// P-4.1 – Eskalasyon, bildirim ve denetim kaydı
import 'enums.dart';

class Escalation {
  const Escalation({
    required this.id,
    required this.incidentId,
    required this.teamId,
    required this.kind,
    required this.severityRank,
    required this.status,
    required this.reason,
    required this.openedBy,
    required this.openedAt,
    this.handoverItemId,
    this.decision,
    this.decidedBy,
  });

  final String id;
  final String incidentId;
  final String teamId;
  final EscalationKind kind;
  final int severityRank;
  final EscalationStatus status;
  final String reason;
  final String openedBy;
  final DateTime openedAt;
  final String? handoverItemId;
  final String? decision;
  final String? decidedBy;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.route,
    required this.actorId,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final NotificationType type;
  final String title;

  /// Dokununca açılacak ekran.
  final String route;
  final String actorId;
  final bool read;
  final DateTime createdAt;
}

class AuditLog {
  const AuditLog({
    required this.id,
    required this.actorId,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.at,
    this.teamId,
  });

  final String id;
  final String actorId;
  final AuditAction action;
  final String targetType;
  final String targetId;
  final String reason;
  final DateTime at;
  final String? teamId;
}
