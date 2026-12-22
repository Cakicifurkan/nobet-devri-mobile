// P-7.8
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/policies/next_task.dart';

import '../support/fixtures.dart';

void main() {
  final next = shift('sabah', 'zeynep', ShiftStatus.planned);
  Handover handover(HandoverStatus status, {bool pending = true}) => Handover(
        id: 'h',
        teamId: 't1',
        fromShiftId: 'gece',
        toShiftId: 'sabah',
        fromUserId: 'ali',
        toUserId: 'zeynep',
        status: status,
        pendingItemIds: [if (pending) 'h_i'],
        itemCount: 1,
      );
  NextTask of(AppUser user,
          {Shift? current, Handover? h, int decisions = 0, int drafts = 0}) =>
      NextTask.of(
        user: user,
        current: current,
        next: next,
        handover: h,
        waitingDecisions: decisions,
        draftItems: drafts,
      );
  final active = shift('gece', 'ali', ShiftStatus.active);
  final handing = shift('gece', 'ali', ShiftStatus.handingOver);

  test('AC-7.15 panel herkese kendi sıradaki işini gösterir (E-04)', () {
    expect(of(ali, current: active), NextTask.startHandover);
    expect(of(zeynep, current: active), NextTask.none);
    expect(of(zeynep), NextTask.startFirstShift);

    final draft = handover(HandoverStatus.draft);
    expect(of(ali, current: handing, h: draft), NextTask.prepareHandover);
    expect(of(zeynep, current: handing, h: draft), NextTask.waitForDraft);

    final sent = handover(HandoverStatus.submitted);
    expect(of(ali, current: handing, h: sent), NextTask.waitForAnswers);
    expect(of(ali, current: handing, h: sent, drafts: 1), NextTask.fixItems);
    expect(of(zeynep, current: handing, h: sent), NextTask.receiveHandover);
    expect(
        of(zeynep,
            current: handing,
            h: handover(HandoverStatus.submitted, pending: false)),
        NextTask.finishReceiving);
    expect(of(kemal, current: handing, h: sent, decisions: 1), NextTask.decide);
    expect(of(ali, current: active, decisions: 1), NextTask.startHandover,
        reason: 'analist karar veremez');
  });
}
