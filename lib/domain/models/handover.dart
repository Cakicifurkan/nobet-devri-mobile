// P-3.2, P-4.1
import 'enums.dart';

class Handover {
  Handover({
    required this.id,
    required this.teamId,
    required this.fromShiftId,
    required this.toShiftId,
    required this.fromUserId,
    required this.toUserId,
    required this.status,
    required Iterable<String> pendingItemIds,
    required this.itemCount,
    this.generalNote = '',
    this.emptyConfirmed = false,
    this.createdAt,
    this.submittedAt,
    this.completedAt,
  }) : pendingItemIds = List.unmodifiable(pendingItemIds);

  final String id;
  final String teamId;
  final String fromShiftId;
  final String toShiftId;
  final String fromUserId;
  final String toUserId;
  final HandoverStatus status;

  /// IK-14: henüz sonuçlanmamış kalemler.
  final List<String> pendingItemIds;
  final int itemCount;
  final String generalNote;

  /// SD-01: kalemsiz devirde gelen nöbetçinin açık onayı.
  final bool emptyConfirmed;
  final DateTime? createdAt;
  final DateTime? submittedAt;
  final DateTime? completedAt;

  Handover copyWith({
    String? toUserId,
    HandoverStatus? status,
    Iterable<String>? pendingItemIds,
    int? itemCount,
    String? generalNote,
    bool? emptyConfirmed,
  }) {
    return Handover(
      id: id,
      teamId: teamId,
      fromShiftId: fromShiftId,
      toShiftId: toShiftId,
      fromUserId: fromUserId,
      toUserId: toUserId ?? this.toUserId,
      status: status ?? this.status,
      pendingItemIds: pendingItemIds ?? this.pendingItemIds,
      itemCount: itemCount ?? this.itemCount,
      generalNote: generalNote ?? this.generalNote,
      emptyConfirmed: emptyConfirmed ?? this.emptyConfirmed,
      createdAt: createdAt,
      submittedAt: submittedAt,
      completedAt: completedAt,
    );
  }
}
