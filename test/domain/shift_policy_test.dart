// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/models/team.dart';
import 'package:nobet_devri/domain/policies/shift_policy.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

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

  group('Yinelenen plan', () {
    // 21 Aralık 2026 pazartesidir.
    final monday = shift('', 'zeynep', ShiftStatus.planned,
        from: DateTime(2026, 12, 21, 4), to: DateTime(2026, 12, 21, 16));

    test('AC-8.1 her gün ve hafta içi plan doğru günleri üretir (FR-83)', () {
      final daily = ShiftPolicy.expand(
          monday, ShiftRepeat.daily, DateTime(2026, 12, 31));
      expect(daily, hasLength(11));
      expect(daily.last.startsAt, DateTime(2026, 12, 31, 4));
      expect(daily.last.endsAt, DateTime(2026, 12, 31, 16));

      final weekdays = ShiftPolicy.expand(
          monday, ShiftRepeat.weekdays, DateTime(2026, 12, 28));
      expect(weekdays.map((s) => s.startsAt.day), [21, 22, 23, 24, 25, 28]);

      expect(
          ShiftPolicy.expand(monday, ShiftRepeat.once, DateTime(2026)),
          [monday]);
    });

    test('AC-8.1 gece yarısını geçen vardiyanın bitişi ertesi güne kalır (SD-16)',
        () {
      final night = shift('', 'ali', ShiftStatus.planned,
          from: DateTime(2026, 12, 30, 16), to: DateTime(2026, 12, 31, 4));
      final series = ShiftPolicy.expand(
          night, ShiftRepeat.daily, DateTime(2026, 12, 31));
      expect(series.last.startsAt, DateTime(2026, 12, 31, 16));
      expect(series.last.endsAt, DateTime(2027, 1, 1, 4));
    });

    test('AC-8.2 seri en çok 31 vardiyadır, boş aralık reddedilir', () {
      expect(
          ShiftPolicy.expand(
              monday, ShiftRepeat.daily, DateTime(2027, 1, 20)),
          hasLength(31));
      expect(
          () => ShiftPolicy.expand(
              monday, ShiftRepeat.daily, DateTime(2027, 1, 21)),
          violates('FR-83'));
      expect(
          () => ShiftPolicy.expand(
              monday, ShiftRepeat.daily, DateTime(2026, 12, 20)),
          violates('FR-83'));
    });

    test('AC-8.3 çakışan gün, tarihiyle söylenir (SD-28)', () {
      final busy = shift('eski', 'ali', ShiftStatus.planned,
          from: DateTime(2026, 12, 23, 10), to: DateTime(2026, 12, 23, 18));
      final series = ShiftPolicy.expand(
          monday, ShiftRepeat.daily, DateTime(2026, 12, 25));
      check(series[0], others: [busy]);
      try {
        for (final s in series) {
          check(s, others: [busy]);
        }
        fail('çakışma bulunmalıydı');
      } on RuleViolation catch (e) {
        expect(e.rule, 'IK-02');
        expect(e.message, contains('23.12.2026'));
      }
    });
  });

  test('AC-8.4 sıradaki vardiya: geçmiş plan ve kendi vardiyası atlanır '
      '(SD-29, IK-06)', () {
    Shift at(String id, String owner, int from) => shift(
        id, owner, ShiftStatus.planned,
        from: t0.add(Duration(hours: from)),
        to: t0.add(Duration(hours: from + 12)));
    final current = shift('simdi', 'ali', ShiftStatus.active);
    final upcoming = [
      at('sonraki', 'zeynep', 8),
      at('kendi', 'ali', -4),
      at('gecmis', 'zeynep', -12),
    ];

    expect(ShiftPolicy.nextFor(current: current, upcoming: upcoming, now: t0)
        ?.id, 'sonraki');
    expect(ShiftPolicy.nextFor(current: null, upcoming: upcoming, now: t0)?.id,
        'kendi', reason: 'nöbet boşken en erken geçerli plan başlar');
    expect(
        ShiftPolicy.nextFor(
            current: current, upcoming: [at('kendi', 'ali', 8)], now: t0),
        isNull);
    expect(ShiftPolicy.isMissed(at('gecmis', 'zeynep', -12), t0), isTrue);
    expect(ShiftPolicy.isMissed(at('kendi', 'ali', -4), t0), isFalse);
  });
}
