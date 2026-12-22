// P-3.2, P-4.1
import 'enums.dart';
import 'handover_note.dart';

class Incident {
  const Incident({
    required this.id,
    required this.teamId,
    required this.title,
    required this.severity,
    required this.status,
    required this.ownerId,
    this.note = HandoverNote.empty,
    this.code = '',
    this.description = '',
    this.ownerShiftId,
    this.activeItemId,
    this.noteUpdatedAt,
    this.lastActivityAt,
    this.handoverCount = 0,
    this.lastHandoverAt,
    this.evidenceCount = 0,
    this.indicatorCount = 0,
    this.assetCount = 0,
    this.outcome,
    this.rootCause,
    this.lessons,
    this.duplicateOfId,
    this.openedAt,
    this.closedAt,
    this.openedBy = '',
    this.closedBy,
  });

  final String id;
  final String teamId;
  final String title;
  final String description;
  final Severity severity;
  final IncidentStatus status;

  /// IK-03: açık olayın her an tek sorumlusu vardır.
  final String ownerId;

  /// Olayı açık olay listesinde tutan vardiya.
  final String? ownerShiftId;

  /// IK-20: doluysa olay bir devrin içindedir.
  final String? activeItemId;

  /// Kullanıcının gördüğü kısa numara, ör. OLY-7KQ2MF.
  final String code;

  /// Canlı devir notu.
  final HandoverNote note;
  final DateTime? noteUpdatedAt;
  final DateTime? lastActivityAt;
  final int handoverCount;
  final DateTime? lastHandoverAt;
  final int evidenceCount;
  final int indicatorCount;
  final int assetCount;
  final IncidentOutcome? outcome;
  final String? rootCause;
  final String? lessons;
  final String? duplicateOfId;
  final DateTime? openedAt;
  final DateTime? closedAt;
  final String openedBy;
  final String? closedBy;

  /// FR-27: not hiç yazılmadıysa ya da sonrasında hareket olduysa.
  bool get isNoteStale {
    final written = noteUpdatedAt;
    if (written == null) return true;
    return lastActivityAt?.isAfter(written) ?? false;
  }

  Incident copyWith({
    Severity? severity,
    IncidentStatus? status,
    String? ownerId,
    IncidentOutcome? outcome,
    String? rootCause,
    String? lessons,
    String? duplicateOfId,
    String? closedBy,
  }) {
    return Incident(
      id: id,
      teamId: teamId,
      title: title,
      description: description,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      ownerShiftId: ownerShiftId,
      activeItemId: activeItemId,
      code: code,
      note: note,
      noteUpdatedAt: noteUpdatedAt,
      lastActivityAt: lastActivityAt,
      handoverCount: handoverCount,
      lastHandoverAt: lastHandoverAt,
      evidenceCount: evidenceCount,
      indicatorCount: indicatorCount,
      assetCount: assetCount,
      outcome: outcome ?? this.outcome,
      rootCause: rootCause ?? this.rootCause,
      lessons: lessons ?? this.lessons,
      duplicateOfId: duplicateOfId ?? this.duplicateOfId,
      openedAt: openedAt,
      closedAt: closedAt,
      openedBy: openedBy,
      closedBy: closedBy ?? this.closedBy,
    );
  }
}

/// Zaman çizelgesindeki tek hareket (IK-24: yalnızca eklenir).
class IncidentEvent {
  const IncidentEvent({
    required this.id,
    required this.type,
    required this.actorId,
    required this.at,
    this.text = '',
    this.fromValue,
    this.toValue,
  });

  final String id;
  final IncidentEventType type;
  final String actorId;
  final DateTime at;
  final String text;
  final String? fromValue;
  final String? toValue;
}

class Asset {
  const Asset({
    required this.id,
    required this.name,
    required this.type,
    required this.criticality,
  });

  final String id;
  final String name;
  final AssetType type;
  final Criticality criticality;
}

/// Tehlike göstergesi (IOC).
class Indicator {
  const Indicator({
    required this.id,
    required this.incidentId,
    required this.type,
    required this.value,
  });

  final String id;
  final String incidentId;
  final IndicatorType type;
  final String value;
}
