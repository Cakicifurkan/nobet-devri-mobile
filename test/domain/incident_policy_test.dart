// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover_item.dart';
import 'package:nobet_devri/domain/models/handover_note.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/policies/handover_policy.dart';
import 'package:nobet_devri/domain/policies/incident_policy.dart';

import '../support/fixtures.dart';

void main() {
  test('AC-4.4 olayı yalnızca yürürlükteki nöbetçi açar (IK-03, SD-25)', () {
    void open(AppUser actor, Shift? current) => IncidentPolicy.checkOpen(
          actor: actor,
          currentShift: current,
          title: 'Şüpheli oturum',
          description: 'Gece 03.00 civarı art arda deneme.',
        );

    open(ali, shift('gece', 'ali', ShiftStatus.active));
    open(ali, shift('gece', 'ali', ShiftStatus.handingOver));
    expect(() => open(zeynep, shift('gece', 'ali', ShiftStatus.active)),
        violates('IK-03'));
    expect(() => open(ali, shift('gece', 'ali', ShiftStatus.planned)),
        violates('IK-03'));
    expect(() => open(ali, null), violates('IK-03'));

    final full = [for (var i = 0; i < 50; i++) 'i$i'];
    open(ali, shift('g', 'ali', ShiftStatus.active, open: full.sublist(1)));
    expect(() => open(ali, shift('g', 'ali', ShiftStatus.active, open: full)),
        violates('SD-25'));
  });

  test('AC-4.5 yalnızca tablodaki durum geçişleri çalışır (FR-45)', () {
    const allowed = {
      ('OPEN', 'INVESTIGATING'),
      ('OPEN', 'RESOLVED'),
      ('INVESTIGATING', 'CONTAINED'),
      ('INVESTIGATING', 'RESOLVED'),
      ('CONTAINED', 'RESOLVED'),
      ('RESOLVED', 'INVESTIGATING'),
    };
    for (final from in IncidentStatus.values) {
      for (final to in IncidentStatus.values) {
        Incident change() => IncidentPolicy.changeStatus(
            actor: ali, incident: incident('i', status: from), next: to);
        if (allowed.contains((from.code, to.code))) {
          expect(change().status, to);
        } else {
          expect(change,
              violates(from == IncidentStatus.closed ? 'IK-17' : 'FR-45'),
              reason: '${from.code} -> ${to.code}');
        }
      }
    }
    expect(
      () => IncidentPolicy.changeStatus(
          actor: kemal,
          incident: incident('i'),
          next: IncidentStatus.contained),
      violates('IK-03'),
    );
  });

  test('AC-4.6 sorumlu önemi yükseltir, kıdemli analist düşürür (IK-19)', () {
    Incident change(AppUser by, Severity next, {String why = reason}) =>
        IncidentPolicy.changeSeverity(
            actor: by,
            incident: incident('i', severity: Severity.high),
            next: next,
            reason: why);

    expect(change(ali, Severity.critical).severity, Severity.critical);
    expect(change(kemal, Severity.low).severity, Severity.low);
    expect(() => change(ali, Severity.low), violates('IK-19'));
    expect(() => change(kemal, Severity.critical), violates('IK-19'));
    expect(() => change(ali, Severity.critical, why: 'acil'),
        violates('IK-19'));
    expect(() => change(ali, Severity.high), violates('IK-19'));
  });

  group('Kapatma', () {
    Incident close(
      AppUser by,
      Incident target, {
      IncidentOutcome outcome = IncidentOutcome.truePositive,
      String rootCause = 'Zayıf parola kullanılmış.',
      String lessons = 'Çok adımlı doğrulama zorunlu olmalı.',
      Incident? original,
    }) =>
        IncidentPolicy.close(
          actor: by,
          incident: target,
          outcome: outcome,
          rootCause: rootCause,
          lessons: lessons,
          duplicateOf: original,
        );
    final resolved = incident('i', status: IncidentStatus.resolved);

    test('AC-4.7 zorunlu alanlar ve yetki aranır (IK-17)', () {
      final closed = close(kemal, resolved);
      expect(closed.status, IncidentStatus.closed);
      expect(closed.closedBy, 'kemal');
      expect(close(admin, resolved).status, IncidentStatus.closed);

      expect(() => close(ali, resolved), violates('IK-17'));
      expect(() => close(kemal, incident('i')), violates('IK-17'),
          reason: 'çözülmemiş olay kapatılamaz');
      expect(() => close(kemal, resolved, rootCause: ' '), violates('IK-17'));
      expect(() => close(kemal, resolved, lessons: ''), violates('IK-17'));
    });

    test('AC-4.8 kritik olayı kendi sorumlusu kapatamaz (IK-18)', () {
      final mine = incident('i',
          owner: 'kemal',
          severity: Severity.critical,
          status: IncidentStatus.resolved);
      expect(() => close(kemal, mine), violates('IK-18'));
      expect(close(selin, mine).status, IncidentStatus.closed);
    });

    test('AC-4.9 tekrar, kendisini ya da başka bir tekrarı gösteremez (SD-24)',
        () {
      Incident asDuplicateOf(Incident? original) => close(kemal, resolved,
          outcome: IncidentOutcome.duplicate, original: original);

      expect(asDuplicateOf(incident('asil')).duplicateOfId, 'asil');
      expect(() => asDuplicateOf(null), violates('SD-24'));
      expect(() => asDuplicateOf(resolved), violates('SD-24'));
      expect(
        () => asDuplicateOf(
            incident('kopya', outcome: IncidentOutcome.duplicate)),
        violates('SD-24'),
      );
    });

    test('AC-4.10 yeniden açılan olay açan kıdemlinin olur (SD-23)', () {
      final closed = close(selin, resolved);
      final reopened = IncidentPolicy.reopen(
          actor: kemal, incident: closed, reason: reason);
      expect(reopened.ownerId, 'kemal');
      expect(reopened.status, IncidentStatus.investigating);
      expect(
        () => IncidentPolicy.reopen(
            actor: ali, incident: closed, reason: reason),
        violates('SD-23'),
      );
      expect(
        () => IncidentPolicy.reopen(
            actor: kemal, incident: resolved, reason: reason),
        violates('SD-23'),
      );
    });
  });

  test('AC-4.11 atama kendine ya da nöbetçiye; devirdeki olay kapalı (IK-20)',
      () {
    final onDuty = shift('sabah', 'zeynep', ShiftStatus.active);
    Incident assign(AppUser by, String to,
            {Incident? target, Shift? current}) =>
        IncidentPolicy.assign(
          actor: by,
          incident: target ?? incident('i'),
          currentShift: current ?? onDuty,
          newOwnerId: to,
          reason: reason,
        );

    expect(assign(kemal, 'kemal').ownerId, 'kemal');
    expect(assign(kemal, 'zeynep').ownerId, 'zeynep');
    expect(() => assign(kemal, 'selin'), violates('IK-20'));
    expect(() => assign(ali, 'zeynep'), violates('IK-20'));
    expect(() => assign(admin, 'zeynep'), violates('IK-20'));
    expect(
      () => assign(kemal, 'zeynep',
          target: incident('i', activeItemId: 'h1_i')),
      violates('IK-20'),
    );
    expect(
      () => assign(kemal, 'zeynep',
          current: shift('s', 'zeynep', ShiftStatus.handingOver)),
      violates('IK-20'),
      reason: 'nöbeti biten kişiye olay atanmaz',
    );
  });

  test('AC-4.23 önemi yükselen olayın eksik kalemi taslağa döner (SD-27)', () {
    HandoverItem item(HandoverNote note) => HandoverItem(
          handoverId: 'h1',
          incidentId: 'i',
          incidentTitle: 'Olay',
          severity: Severity.medium,
          status: HandoverItemStatus.pending,
          note: note,
        );
    const noRisk = HandoverNote(
        summary: 'Oturum denemeleri sürüyor.', nextStep: 'Kayıtları incele.');

    final incomplete =
        HandoverPolicy.syncSeverity(item(noRisk), Severity.high);
    expect(incomplete.severity, Severity.high);
    expect(incomplete.status, HandoverItemStatus.draft);

    final complete =
        HandoverPolicy.syncSeverity(item(fullNote), Severity.high);
    expect(complete.status, HandoverItemStatus.pending);
  });

  test('AC-4.24 nottan sonra hareket olursa not güncel değildir (FR-27)', () {
    expect(incident('i').isNoteStale, isTrue, reason: 'not hiç yazılmamış');
    expect(
        incident('i', noteUpdatedAt: t0, lastActivityAt: t0).isNoteStale,
        isFalse);
    expect(
      incident('i',
              noteUpdatedAt: t0,
              lastActivityAt: t0.add(const Duration(minutes: 1)))
          .isNoteStale,
      isTrue,
    );
  });
}
