// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/models/team.dart';
import 'package:nobet_devri/domain/policies/shift_policy.dart';

import '../support/fixtures.dart';

void main() {
  void check(Shift plan, {List<Shift> others = const [], bool byAdmin = true}) =>
      ShiftPolicy.checkPlan(
        actor: byAdmin ? admin : kemal,
        team: team,
        plan: plan,
        owner: ali,
        othersOfOwner: others,
      );

  final night = shift('gece', 'ali', ShiftStatus.planned);

  test('AC-4.1 çakışan vardiya planlanamaz, uç uca vardiya planlanır (IK-02)',
      () {
    final overlapping = shift('x', 'ali', ShiftStatus.planned,
        from: t0.add(const Duration(hours: 7)),
        to: t0.add(const Duration(hours: 15)));
    final touching = shift('y', 'ali', ShiftStatus.planned,
        from: t0.add(const Duration(hours: 8)),
        to: t0.add(const Duration(hours: 16)));

    expect(() => check(overlapping, others: [night]), violates('IK-02'));
    check(touching, others: [night]);
    check(night, others: [night]); // kendisiyle çakışmaz
    check(overlapping, others: [shift('eski', 'ali', ShiftStatus.closed)]);
  });

  test('vardiya 1-24 saat sürer ve yalnızca admin planlar', () {
    Shift lasting(Duration d) => shift('s', 'ali', ShiftStatus.planned,
        from: t0, to: t0.add(d));

    check(lasting(const Duration(hours: 1)));
    check(lasting(const Duration(hours: 24)));
    expect(() => check(lasting(const Duration(minutes: 59))),
        violates('FR-18'));
    expect(() => check(lasting(const Duration(hours: 25))), violates('FR-18'));
    expect(() => check(lasting(const Duration(hours: -8))), violates('FR-18'));
    expect(() => check(night, byAdmin: false), violates('FR-18'));
  });

  test('nöbetçi, ekipten etkin bir analist olmalı (IK-02)', () {
    for (final owner in [
      denetci,
      user('uzak', UserRole.analyst, team: 't2'),
      user('pasif', UserRole.analyst, status: UserStatus.disabled),
    ]) {
      expect(
        () => ShiftPolicy.checkPlan(
            actor: admin,
            team: team,
            plan: night,
            owner: owner,
            othersOfOwner: const []),
        violates('IK-02'),
      );
    }
  });

  test('AC-4.2 yürürlükte vardiya varken ikincisi başlatılamaz (IK-01)', () {
    final started =
        ShiftPolicy.startFirst(actor: ali, team: team, shift: night);
    expect(started.status, ShiftStatus.active);

    const busy = Team(id: 't1', name: 'SOC', currentShiftId: 'gunduz');
    expect(() => ShiftPolicy.startFirst(actor: ali, team: busy, shift: night),
        violates('IK-01'));
    expect(
        () => ShiftPolicy.startFirst(actor: zeynep, team: team, shift: night),
        violates('IK-02'));
  });

  test('AC-4.3 başlamış ya da devrin hedefi olan vardiya düzenlenemez', () {
    ShiftPolicy.checkEditable(actor: admin, shift: night);
    expect(
      () => ShiftPolicy.checkEditable(
          actor: admin, shift: shift('s', 'ali', ShiftStatus.active)),
      violates('FR-19'),
    );
    expect(
      () => ShiftPolicy.checkEditable(
          actor: admin,
          shift: shift('s', 'ali', ShiftStatus.planned,
              incomingHandoverId: 'h1')),
      violates('FR-19'),
    );
  });
}
