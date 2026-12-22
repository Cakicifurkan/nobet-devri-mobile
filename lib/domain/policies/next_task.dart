// P-7.3 – "Şimdi ne yapmalıyım?" sorusunun cevabı (E-04)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/handover.dart';
import '../models/shift.dart';

enum NextTask {
  receiveHandover,
  finishReceiving,
  fixItems,
  waitForAnswers,
  prepareHandover,
  startHandover,
  startFirstShift,
  waitForDraft,
  decide,
  none;

  /// Sıra önemlidir: önce başkasının beklediği işler gelir.
  static NextTask of({
    required AppUser user,
    required Shift? current,
    required Shift? next,
    required Handover? handover,
    required int waitingDecisions,
    required int draftItems,
  }) {
    final open = handover != null && !handover.status.isFinal;
    if (open && handover.toUserId == user.uid) {
      if (handover.status == HandoverStatus.draft) return waitForDraft;
      return handover.pendingItemIds.isEmpty
          ? finishReceiving
          : receiveHandover;
    }
    if (open && handover.fromUserId == user.uid) {
      if (handover.status == HandoverStatus.draft) return prepareHandover;
      return draftItems > 0 ? fixItems : waitForAnswers;
    }
    final mayDecide = user.isSenior || user.isAdmin;
    if (mayDecide && waitingDecisions > 0) return decide;
    if (current == null && next?.ownerId == user.uid) return startFirstShift;
    if (current?.ownerId == user.uid &&
        current?.status == ShiftStatus.active) {
      return startHandover;
    }
    return none;
  }
}
