// P-4.4 – Kanıt zinciri kuralları (IK-21, IK-22)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/evidence.dart';
import '../models/incident.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';
import 'incident_policy.dart';

abstract final class EvidencePolicy {
  static final _sha256 = RegExp(r'^[0-9a-f]{64}$');
  static const hashMessage =
      'SHA-256 özeti 64 karakter olmalı ve yalnızca 0-9, a-f içermeli.';

  static String normalizeHash(String value) => value.trim().toLowerCase();

  static bool isHash(String value) => _sha256.hasMatch(normalizeHash(value));

  static CustodyEvent add({
    required AppUser actor,
    required Incident incident,
    required Evidence evidence,
    required DateTime now,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    if (incident.evidenceCount >= Limits.maxEvidence) {
      throw const RuleViolation(
          'FR-54', 'Bir olaya en çok 50 kanıt eklenebilir.');
    }
    if (!Limits.evidenceName.accepts(evidence.name)) {
      throw RuleViolation('FR-54', Limits.evidenceName.message);
    }
    if (!Limits.sourceLocation.accepts(evidence.sourceLocation)) {
      throw RuleViolation('FR-54', Limits.sourceLocation.message);
    }
    if (!isHash(evidence.sha256)) {
      throw const RuleViolation('FR-54', hashMessage);
    }
    if (evidence.collectedAt.isAfter(now)) {
      throw const RuleViolation('FR-54', 'Alınma anı gelecekte olamaz.');
    }
    return CustodyEvent(
      type: CustodyType.collected,
      actorId: actor.uid,
      evidenceId: evidence.id,
      toUserId: actor.uid,
      reason: 'Kanıt alındı: ${evidence.sourceLocation.trim()}',
    );
  }

  /// FR-58: eşleşmeyen özet hata değildir; sonuç olarak zincire yazılır.
  static CustodyEvent verify({
    required AppUser actor,
    required Incident incident,
    required Evidence evidence,
    required String computedHash,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    _requireValid(evidence);
    if (!isHash(computedHash)) {
      throw const RuleViolation('FR-58', hashMessage);
    }
    final matches = normalizeHash(computedHash) == evidence.sha256;
    return CustodyEvent(
      type: matches ? CustodyType.hashVerified : CustodyType.hashMismatch,
      actorId: actor.uid,
      evidenceId: evidence.id,
      reason: matches
          ? 'Özet eşleşti.'
          : 'Özet eşleşmedi. Girilen: ${normalizeHash(computedHash)}',
    );
  }

  static CustodyEvent voidEvidence({
    required AppUser actor,
    required Incident incident,
    required Evidence evidence,
    required String reason,
  }) {
    IncidentPolicy.requireOwner(actor, incident);
    _requireValid(evidence);
    if (!Limits.reason.accepts(reason)) {
      throw RuleViolation('IK-22', Limits.reason.message);
    }
    return CustodyEvent(
      type: CustodyType.voided,
      actorId: actor.uid,
      evidenceId: evidence.id,
      reason: reason.trim(),
    );
  }

  /// IK-21: sorumlu değişince olayın bütün kanıtlarını kapsayan tek halka.
  static CustodyEvent transfer({
    required Incident before,
    required String newOwnerId,
    required String actorId,
    required String reason,
  }) {
    if (before.ownerId == newOwnerId) {
      throw const RuleViolation(
          'IK-21', 'Sorumlu değişmeden zilyetlik geçirilemez.');
    }
    return CustodyEvent(
      type: CustodyType.transferred,
      actorId: actorId,
      fromUserId: before.ownerId,
      toUserId: newOwnerId,
      reason: reason,
    );
  }

  static void _requireValid(Evidence evidence) {
    if (evidence.voided) {
      throw const RuleViolation(
          'IK-22', 'Geçersiz sayılmış kanıt değiştirilemez.');
    }
  }
}
