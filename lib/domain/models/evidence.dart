// P-4.1
import 'enums.dart';

class Evidence {
  const Evidence({
    required this.id,
    required this.incidentId,
    required this.name,
    required this.type,
    required this.sha256,
    required this.sourceLocation,
    required this.collectedAt,
    required this.collectedBy,
    this.description = '',
    this.voided = false,
    this.voidReason,
    this.voidedBy,
    this.createdAt,
  });

  final String id;
  final String incidentId;
  final String name;
  final EvidenceType type;
  final String sha256;
  final String sourceLocation;
  final DateTime collectedAt;
  final String collectedBy;
  final String description;
  final bool voided;
  final String? voidReason;
  final String? voidedBy;
  final DateTime? createdAt;
}

/// Kanıt zincirinin tek halkası (IK-24: yalnızca eklenir).
class CustodyEvent {
  const CustodyEvent({
    required this.type,
    required this.actorId,
    required this.reason,
    this.id = '',
    this.evidenceId,
    this.fromUserId,
    this.toUserId,
    this.at,
  });

  final String id;
  final CustodyType type;
  final String actorId;
  final String reason;

  /// Boşsa halka, olayın o anki bütün geçerli kanıtlarını kapsar (IK-21).
  final String? evidenceId;
  final String? fromUserId;
  final String? toUserId;
  final DateTime? at;

  /// Bu halka verilen kanıtın zincirinde görünür mü?
  bool covers(Evidence evidence) {
    if (evidenceId != null) return evidenceId == evidence.id;
    final linked = at;
    final added = evidence.createdAt;
    return linked == null || added == null || !linked.isBefore(added);
  }
}
