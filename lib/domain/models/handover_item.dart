// P-3.2, P-4.1
import 'enums.dart';
import 'handover_note.dart';

class HandoverItem {
  const HandoverItem({
    required this.handoverId,
    required this.incidentId,
    required this.incidentTitle,
    required this.severity,
    required this.status,
    required this.note,
    this.readBack,
    this.rejectReason,
    this.rejectedBy,
    this.decision,
    this.decisionReason,
    this.decidedBy,
    this.correctionCount = 0,
    this.updatedAt,
  });

  final String handoverId;
  final String incidentId;
  final String incidentTitle;
  final Severity severity;
  final HandoverItemStatus status;
  final HandoverNote note;
  final String? readBack;
  final String? rejectReason;

  /// IK-12: gelen nöbetçi sonradan değişse bile reddeden kişi bellidir.
  final String? rejectedBy;
  final HandoverDecision? decision;
  final String? decisionReason;
  final String? decidedBy;

  /// IK-11: en çok bir kez düzeltmeye gönderilebilir.
  final int correctionCount;
  final DateTime? updatedAt;

  /// Aynı olay bir devire iki kez giremesin diye kimlik ikisinden türetilir.
  String get id => idFor(handoverId, incidentId);

  static String idFor(String handoverId, String incidentId) =>
      '${handoverId}_$incidentId';

  bool get isComplete => note.isCompleteFor(severity);

  HandoverItem copyWith({
    Severity? severity,
    HandoverItemStatus? status,
    HandoverNote? note,
    String? readBack,
    String? rejectReason,
    String? rejectedBy,
    HandoverDecision? decision,
    String? decisionReason,
    String? decidedBy,
    int? correctionCount,
  }) {
    return HandoverItem(
      handoverId: handoverId,
      incidentId: incidentId,
      incidentTitle: incidentTitle,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      note: note ?? this.note,
      readBack: readBack ?? this.readBack,
      rejectReason: rejectReason ?? this.rejectReason,
      rejectedBy: rejectedBy ?? this.rejectedBy,
      decision: decision ?? this.decision,
      decisionReason: decisionReason ?? this.decisionReason,
      decidedBy: decidedBy ?? this.decidedBy,
      correctionCount: correctionCount ?? this.correctionCount,
      updatedAt: updatedAt,
    );
  }
}
