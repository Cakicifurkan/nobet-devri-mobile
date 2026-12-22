// P-7.8
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/presentation/dashboard/dashboard_cubit.dart';

import '../support/fixtures.dart';

void main() {
  bool isSenior(String uid) => uid == 'kemal';

  test('AC-7.16 gelen nöbetçinin kabul ettiği olay sahipsiz sayılmaz (SD-05)',
      () {
    Handover to(String uid) => Handover(
          id: 'h',
          teamId: 't1',
          fromShiftId: 'gece',
          toShiftId: 'sabah',
          fromUserId: 'ali',
          toUserId: uid,
          status: HandoverStatus.submitted,
          pendingItemIds: const ['h_i2'],
          itemCount: 2,
        );
    DashboardState state(Handover? handover) => DashboardState(
          ready: true,
          current: shift('gece', 'ali', ShiftStatus.handingOver),
          handover: handover,
          team: [
            incident('i1', owner: 'zeynep'),
            incident('i2', activeItemId: 'h_i2'),
          ],
        );

    expect(state(to('zeynep')).strandedFor(kemal, isSenior), isEmpty);
    expect(state(null).strandedFor(kemal, isSenior), isEmpty,
        reason: 'devir henüz yüklenmediyse yanlış uyarı gösterilmez');
    // Gelen nöbetçi değişirse kabul edilen olay gerçekten ortada kalır.
    expect(state(to('can')).strandedFor(kemal, isSenior).single.id, 'i1');
    expect(state(to('can')).strandedFor(ali, isSenior), isEmpty,
        reason: 'uyarı yalnızca kıdemli analiste');
  });

  test('AC-7.16 vardiya kapandıktan sonra eski nöbetçide kalan olay görünür',
      () {
    final state = DashboardState(
      ready: true,
      current: shift('sabah', 'can', ShiftStatus.active),
      team: [incident('i1', owner: 'zeynep'), incident('i2', owner: 'kemal')],
    );
    expect(state.strandedFor(kemal, isSenior).single.id, 'i1');
  });
}
