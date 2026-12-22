// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/policies/access_policy.dart';

import '../support/fixtures.dart';

void main() {
  test('AC-4.17 kimse kendi yetkisini değiştiremez (IK-26)', () {
    expect(
      () => AccessPolicy.changeAccess(
          actor: admin,
          target: admin,
          role: UserRole.auditor,
          teamId: null,
          openIncidents: 0,
          openShifts: 0),
      violates('IK-26'),
    );
    expect(
      () => AccessPolicy.changeStatus(
          actor: admin, target: admin, status: UserStatus.disabled),
      violates('IK-26'),
    );
    expect(
      () => AccessPolicy.changeStatus(
          actor: kemal, target: ali, status: UserStatus.disabled),
      violates('FR-10'),
    );
  });

  test('AC-4.17 üstünde iş olan kişi değiştirilemez (SD-19)', () {
    void change({int incidents = 0, int shifts = 0}) =>
        AccessPolicy.changeAccess(
            actor: admin,
            target: ali,
            role: UserRole.seniorAnalyst,
            teamId: 't1',
            openIncidents: incidents,
            openShifts: shifts);

    change();
    expect(() => change(incidents: 2), violates('SD-19'));
    expect(() => change(shifts: 1), violates('SD-19'));
    expect(
      () => AccessPolicy.changeStatus(
          actor: admin,
          target: ali,
          status: UserStatus.disabled,
          openIncidents: 1),
      violates('SD-19'),
    );
  });

  test('AC-4.17 kullanıcı silinemez (IK-27)', () {
    expect(AccessPolicy.deleteUser, violates('IK-27'));
  });

  test('onay rol ve ekip verir; analist ekipsiz onaylanamaz (FR-08)', () {
    final waiting =
        user('yeni', null, team: null, status: UserStatus.pendingApproval);

    final approved = AccessPolicy.approve(
        actor: admin, target: waiting, role: UserRole.analyst, teamId: 't1');
    expect(approved.isActive, isTrue);
    expect(approved.teamId, 't1');

    expect(
      () => AccessPolicy.approve(
          actor: admin, target: waiting, role: UserRole.analyst, teamId: null),
      violates('FR-08'),
    );
    final auditor = AccessPolicy.approve(
        actor: admin, target: waiting, role: UserRole.auditor, teamId: 't1');
    expect(auditor.teamId, isNull, reason: 'denetçi ekibe bağlı değildir');
  });

  test('AC-4.18 analist yalnızca kendi ekibini okur (IK-28)', () {
    AccessPolicy.requireTeam(ali, 't1');
    AccessPolicy.requireTeam(admin, 't2');
    AccessPolicy.requireTeam(denetci, 't2');
    expect(() => AccessPolicy.requireTeam(ali, 't2'), violates('IK-28'));
    expect(
      () => AccessPolicy.requireTeam(
          user('pasif', UserRole.admin,
              team: null, status: UserStatus.disabled),
          't1'),
      violates('IK-28'),
    );
  });

  test('ekranlar role göre açılır (FR-12, FR-13)', () {
    bool can(UserRole role, String path) => AccessPolicy.canOpen(role, path);

    expect(can(UserRole.admin, Screens.management), isTrue);
    expect(can(UserRole.seniorAnalyst, Screens.management), isFalse);
    expect(can(UserRole.auditor, Screens.decisions), isFalse);
    expect(can(UserRole.analyst, Screens.reports), isFalse);
    expect(can(UserRole.analyst, Screens.receiveHandover('h1')), isTrue);
    expect(can(UserRole.admin, Screens.prepareHandover('h1')), isFalse);
    expect(can(UserRole.auditor, Screens.newIncident), isFalse);
    expect(can(UserRole.auditor, Screens.incident('i1')), isTrue);
  });
}
