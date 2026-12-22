// P-3.4
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/domain/models/handover_note.dart';
import 'package:nobet_devri/domain/models/incident.dart';
import 'package:nobet_devri/domain/models/shift.dart';
import 'package:nobet_devri/domain/policies/handover_policy.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

const reason = 'Özet eksik, hangi sunucunun etkilendiği yazmıyor.';
const readBack = 'Sabah ilk iş yedekten geri dönüşü doğrulayacağım.';

const fullNote = HandoverNote(
  summary: 'Şüpheli oturum açma denemeleri sürüyor.',
  nextStep: 'VPN kayıtlarını incele.',
  riskAndCondition: 'Deneme sayısı 100 olursa hesabı kilitle.',
);

AppUser user(String uid, UserRole role,
        {String? team = 't1', UserStatus status = UserStatus.active}) =>
    AppUser(uid: uid, displayName: uid, role: role, teamId: team, status: status);

final ali = user('ali', UserRole.analyst);
final zeynep = user('zeynep', UserRole.analyst);
final kemal = user('kemal', UserRole.seniorAnalyst);
final admin = user('admin', UserRole.admin, team: null);
final denetci = user('denetci', UserRole.auditor, team: null);

Incident incident(
  String id, {
  Severity severity = Severity.medium,
  HandoverNote note = fullNote,
  String owner = 'ali',
  IncidentStatus status = IncidentStatus.investigating,
}) =>
    Incident(
      id: id,
      teamId: 't1',
      title: 'Olay $id',
      severity: severity,
      status: status,
      ownerId: owner,
      note: note,
    );

Shift shift(String id, String owner, ShiftStatus status,
        {List<String> open = const []}) =>
    Shift(
      id: id,
      teamId: 't1',
      name: id,
      ownerId: owner,
      startsAt: DateTime.utc(2026, 12, 22, 20),
      endsAt: DateTime.utc(2026, 12, 23, 4),
      status: status,
      openIncidentIds: open,
    );

HandoverDraft startWith(List<Incident> incidents,
        {AppUser? from, AppUser? to}) =>
    HandoverPolicy.start(
      actor: from ?? ali,
      handoverId: 'h1',
      current: shift('gece', (from ?? ali).uid, ShiftStatus.active,
          open: [for (final i in incidents) i.id]),
      next: shift('sabah', (to ?? zeynep).uid, ShiftStatus.planned),
      openIncidents: incidents,
    );

HandoverDraft submitted(List<Incident> incidents,
    {AppUser? from, AppUser? to}) {
  final draft = startWith(incidents, from: from, to: to);
  return HandoverPolicy.submit(
    actor: from ?? ali,
    handover: draft.handover,
    items: draft.items,
    fromShift: draft.fromShift,
  );
}

HandoverStep rejected(HandoverDraft draft, {AppUser? by}) =>
    HandoverPolicy.reject(
      actor: by ?? zeynep,
      handover: draft.handover,
      item: draft.items.first,
      reason: reason,
    );

Matcher violates(String rule) =>
    throwsA(isA<RuleViolation>().having((e) => e.rule, 'rule', rule));

void main() {
  group('Başlatma', () {
    test('AC-3.1 her açık olay canlı nottan dolu bir kalem olur (IK-04)', () {
      final draft = startWith([
        incident('i1'),
        incident('i2', severity: Severity.critical),
      ]);

      expect(draft.items, hasLength(2));
      expect(draft.items.first.incidentId, 'i2', reason: 'önce en önemli olay');
      expect(draft.items.first.note.summary, fullNote.summary);
      expect(draft.items.every((i) => i.status == HandoverItemStatus.draft),
          isTrue);
      expect(draft.handover.pendingItemIds.toSet(), {'h1_i1', 'h1_i2'});
      expect(draft.fromShift.status, ShiftStatus.handingOver);
    });

    test('AC-3.2 eksik ya da fazla olayla devir başlamaz (IK-04)', () {
      void start(List<String> onShift, List<Incident> given) =>
          HandoverPolicy.start(
            actor: ali,
            handoverId: 'h1',
            current: shift('gece', 'ali', ShiftStatus.active, open: onShift),
            next: shift('sabah', 'zeynep', ShiftStatus.planned),
            openIncidents: given,
          );

      expect(() => start(['i1', 'i2'], [incident('i1')]), violates('IK-04'));
      expect(() => start(['i1'], [incident('i1'), incident('i2')]),
          violates('IK-04'));
      expect(() => start(['i1'], [incident('i1', owner: 'zeynep')]),
          violates('IK-04'));
    });

    test('AC-3.3 ardıl vardiya ve farklı nöbetçi şarttır (IK-06, SD-06)', () {
      final current = shift('gece', 'ali', ShiftStatus.active);

      expect(
        () => HandoverPolicy.start(
            actor: ali,
            handoverId: 'h1',
            current: current,
            next: null,
            openIncidents: const []),
        violates('SD-06'),
      );
      expect(() => startWith(const [], to: ali), violates('IK-06'));
    });

    test('yürürlükte olmayan vardiyadan devir başlamaz (IK-01)', () {
      for (final status in [
        ShiftStatus.planned,
        ShiftStatus.handingOver,
        ShiftStatus.closed,
      ]) {
        expect(
          () => HandoverPolicy.start(
            actor: ali,
            handoverId: 'h1',
            current: shift('gece', 'ali', status),
            next: shift('sabah', 'zeynep', ShiftStatus.planned),
            openIncidents: const [],
          ),
          violates('IK-01'),
        );
      }
    });

    test('vardiyanın nöbetçisi olmayan ya da pasif kullanıcı başlatamaz', () {
      void startAs(AppUser actor) => HandoverPolicy.start(
            actor: actor,
            handoverId: 'h1',
            current: shift('gece', 'ali', ShiftStatus.active),
            next: shift('sabah', 'zeynep', ShiftStatus.planned),
            openIncidents: const [],
          );

      expect(() => startAs(kemal), violates('IK-02'));
      expect(
        () => startAs(
            user('ali', UserRole.analyst, status: UserStatus.disabled)),
        violates('SD-21'),
      );
    });
  });

  group('Gönderme', () {
    test('AC-3.4 zorunlu alanı eksik kalem varken devir gönderilemez (IK-05)',
        () {
      const noRisk = HandoverNote(
          summary: 'Şüpheli oturum açma sürüyor.', nextStep: 'Kayıtları incele.');

      expect(() => submitted([incident('i1', note: HandoverNote.empty)]),
          violates('IK-05'));
      expect(
        () => submitted([
          incident('i1',
              note: const HandoverNote(
                  summary: '              ', nextStep: 'Kayıtları incele.')),
        ]),
        violates('IK-05'),
        reason: 'yalnızca boşluk, boş sayılır',
      );
      expect(
        () => submitted(
            [incident('i1', severity: Severity.high, note: noRisk)]),
        violates('IK-05'),
        reason: 'HIGH olayda risk alanı zorunlu',
      );
      expect(submitted([incident('i1', note: noRisk)]).handover.status,
          HandoverStatus.submitted,
          reason: 'MEDIUM olayda risk alanı isteğe bağlı');
    });

    test('eksik kalem giden nöbetçi tarafından tamamlanıp gönderilir', () {
      final draft = startWith([incident('i1', note: HandoverNote.empty)]);
      final edited = HandoverPolicy.editItem(
        actor: ali,
        handover: draft.handover,
        item: draft.items.single,
        note: fullNote,
      );
      final sent = HandoverPolicy.submit(
        actor: ali,
        handover: draft.handover,
        items: [edited],
        fromShift: draft.fromShift,
      );

      expect(sent.items.single.status, HandoverItemStatus.pending);
      expect(
        () => HandoverPolicy.editItem(
            actor: zeynep,
            handover: draft.handover,
            item: draft.items.single,
            note: fullNote),
        violates('IK-13'),
      );
    });

    test('taslak iptal edilince vardiya yeniden yürürlüğe girer', () {
      final draft = startWith([incident('i1')]);
      final cancelled = HandoverPolicy.cancel(
        actor: ali,
        handover: draft.handover,
        items: draft.items,
        fromShift: draft.fromShift,
      );

      expect(cancelled.handover.status, HandoverStatus.cancelled);
      expect(cancelled.fromShift.status, ShiftStatus.active);

      final sent = submitted([incident('i1')]);
      expect(
        () => HandoverPolicy.cancel(
            actor: ali,
            handover: sent.handover,
            items: sent.items,
            fromShift: sent.fromShift),
        violates('IK-16'),
      );
    });
  });

  group('Kabul ve ret', () {
    test('AC-3.5 kabul tek kalemi ve yalnızca o olayın sorumluluğunu geçirir '
        '(IK-07, IK-13)', () {
      final sent = submitted([incident('i1'), incident('i2')]);
      final item = sent.items.firstWhere((i) => i.incidentId == 'i1');
      final step = HandoverPolicy.accept(
          actor: zeynep, handover: sent.handover, item: item);

      expect(step.item.status, HandoverItemStatus.accepted);
      expect(step.newOwnerId, 'zeynep');
      expect(step.handover.pendingItemIds, ['h1_i2']);
      expect(
        () => HandoverPolicy.accept(
            actor: ali, handover: sent.handover, item: item),
        violates('IK-07'),
        reason: 'giden nöbetçi kabul edemez',
      );
    });

    test('AC-3.6 HIGH ve CRITICAL geri okuma ister, LOW ve MEDIUM istemez '
        '(IK-08)', () {
      for (final severity in Severity.values) {
        final sent = submitted([incident('i1', severity: severity)]);
        HandoverStep accept(String text) => HandoverPolicy.accept(
            actor: zeynep,
            handover: sent.handover,
            item: sent.items.single,
            readBack: text);

        expect(accept(readBack).item.readBack, readBack);
        if (severity.needsReadBack) {
          expect(() => accept(''), violates('IK-08'));
          expect(() => accept('tamam'), violates('IK-08'));
        } else {
          expect(accept('').item.status, HandoverItemStatus.accepted);
        }
      }
    });

    test('AC-3.7 ret gerekçe ister ve sorumluluğu değiştirmez (IK-09, IK-13)',
        () {
      final sent = submitted([incident('i1')]);
      final step = rejected(sent);

      expect(step.item.status, HandoverItemStatus.rejected);
      expect(step.item.rejectReason, reason);
      expect(step.newOwnerId, isNull);
      expect(step.handover.pendingItemIds, ['h1_i1']);
      expect(
        () => HandoverPolicy.reject(
            actor: zeynep,
            handover: sent.handover,
            item: sent.items.single,
            reason: 'Olmaz'),
        violates('IK-09'),
      );
    });
  });

  group('Karar', () {
    HandoverStep decide(HandoverStep step, HandoverDecision decision,
            {AppUser? by, String why = reason}) =>
        HandoverPolicy.decide(
          actor: by ?? kemal,
          handover: step.handover,
          item: step.item,
          decision: decision,
          reason: why,
        );

    test('AC-3.8 üç karar da doğru sonucu verir, admin üstlenemez (IK-10)', () {
      final step = rejected(submitted([incident('i1')]));

      final assigned = decide(step, HandoverDecision.assignToIncoming);
      expect(assigned.item.status, HandoverItemStatus.settled);
      expect(assigned.newOwnerId, 'zeynep');
      expect(assigned.handover.pendingItemIds, isEmpty);

      final taken = decide(step, HandoverDecision.takeOver);
      expect(taken.item.status, HandoverItemStatus.settled);
      expect(taken.newOwnerId, 'kemal');

      final sentBack = decide(step, HandoverDecision.sendBack);
      expect(sentBack.item.status, HandoverItemStatus.draft);
      expect(sentBack.newOwnerId, isNull);
      expect(sentBack.handover.pendingItemIds, ['h1_i1']);

      expect(decide(step, HandoverDecision.assignToIncoming, by: admin).newOwnerId,
          'zeynep');
      expect(() => decide(step, HandoverDecision.takeOver, by: admin),
          violates('IK-10'));
      expect(() => decide(step, HandoverDecision.takeOver, by: denetci),
          violates('IK-10'));
      expect(() => decide(step, HandoverDecision.takeOver, why: 'kısa'),
          violates('IK-10'));
    });

    test('AC-3.9 kalem ikinci kez düzeltmeye gönderilemez (IK-11)', () {
      final first = decide(
          rejected(submitted([incident('i1')])), HandoverDecision.sendBack);
      final resent = HandoverPolicy.submitItem(
          actor: ali, handover: first.handover, item: first.item);
      final again = HandoverPolicy.reject(
          actor: zeynep,
          handover: resent.handover,
          item: resent.item,
          reason: reason);

      expect(() => decide(again, HandoverDecision.sendBack), violates('IK-11'));
      expect(decide(again, HandoverDecision.takeOver).newOwnerId, 'kemal');
    });

    test('AC-3.10 taraf olan kişi karar veremez (IK-12)', () {
      final selin = user('selin', UserRole.seniorAnalyst);

      final outgoingIsSenior =
          rejected(submitted([incident('i1', owner: 'kemal')], from: kemal));
      expect(() => decide(outgoingIsSenior, HandoverDecision.takeOver),
          violates('IK-12'));

      final incomingIsSenior =
          rejected(submitted([incident('i1')], to: kemal), by: kemal);
      expect(() => decide(incomingIsSenior, HandoverDecision.takeOver),
          violates('IK-12'));
      expect(
          decide(incomingIsSenior, HandoverDecision.takeOver, by: selin)
              .newOwnerId,
          'selin');
    });

    test('AC-3.10 reddeden kişi, nöbetçilikten alınsa da karar veremez (IK-12)',
        () {
      final step = rejected(submitted([incident('i1')], to: kemal), by: kemal);
      final changed = HandoverPolicy.changeIncoming(
        actor: admin,
        handover: step.handover,
        fromShift: shift('gece', 'ali', ShiftStatus.handingOver),
        toShift: shift('sabah', 'kemal', ShiftStatus.planned),
        newIncoming: zeynep,
        reason: reason,
      );

      expect(changed.handover.toUserId, 'zeynep');
      expect(
        () => HandoverPolicy.decide(
            actor: kemal,
            handover: changed.handover,
            item: step.item,
            decision: HandoverDecision.takeOver,
            reason: reason),
        violates('IK-12'),
      );
    });
  });

  group('Tamamlama', () {
    final from = shift('gece', 'ali', ShiftStatus.handingOver);
    final to = shift('sabah', 'zeynep', ShiftStatus.planned);

    HandoverCompletion complete(Handover handover,
            {AppUser? by, bool confirmEmpty = false}) =>
        HandoverPolicy.complete(
          actor: by ?? zeynep,
          handover: handover,
          fromShift: from,
          toShift: to,
          confirmEmpty: confirmEmpty,
        );

    test('AC-3.11 bekleyen kalem varken tamamlanamaz (IK-14)', () {
      final sent = submitted([incident('i1')]);

      expect(() => complete(sent.handover), violates('IK-14'));
      expect(() => complete(rejected(sent).handover), violates('IK-14'),
          reason: 'reddedilen kalem de beklemededir');
    });

    test('AC-3.12 devir, iki vardiya ve ekip birlikte ilerler (IK-15)', () {
      final sent = submitted([incident('i1')]);
      final step = HandoverPolicy.accept(
          actor: zeynep, handover: sent.handover, item: sent.items.single);
      final done = complete(step.handover);

      expect(done.handover.status, HandoverStatus.completed);
      expect(done.fromShift.status, ShiftStatus.closed);
      expect(done.toShift.status, ShiftStatus.active);
      expect(done.currentShiftId, 'sabah');
      expect(() => complete(step.handover, by: ali), violates('IK-07'));
      expect(
        () => HandoverPolicy.complete(
            actor: zeynep,
            handover: step.handover,
            fromShift: from,
            toShift: shift('sabah', 'zeynep', ShiftStatus.active)),
        violates('IK-15'),
        reason: 'gelen vardiya bu arada başlamışsa hiçbir şey yazılmaz',
      );
    });

    test('AC-3.13 sonuçlanmış kalem ve tamamlanmış devir değişmez (IK-16)', () {
      final sent = submitted([incident('i1'), incident('i2')]);
      final step = HandoverPolicy.accept(
          actor: zeynep, handover: sent.handover, item: sent.items.first);

      expect(
        () => HandoverPolicy.reject(
            actor: zeynep,
            handover: step.handover,
            item: step.item,
            reason: reason),
        violates('IK-16'),
      );
      expect(
        () => HandoverPolicy.accept(
            actor: zeynep, handover: step.handover, item: sent.items.first),
        violates('IK-16'),
        reason: 'ikinci cihaz eski kalemi gönderirse (SD-11)',
      );

      final empty = submitted(const []);
      final done = complete(empty.handover, confirmEmpty: true);
      expect(() => complete(done.handover, confirmEmpty: true),
          violates('IK-16'));
    });

    test('AC-3.14 kalemsiz devir açık onay ister (SD-01)', () {
      final sent = submitted(const []);

      expect(() => complete(sent.handover), violates('SD-01'));
      final done = complete(sent.handover, confirmEmpty: true);
      expect(done.handover.emptyConfirmed, isTrue);
    });
  });

  group('Devir sürerken', () {
    test('AC-3.15 yeni olay taslak kalem olur ve tamamlamayı bekletir (SD-02)',
        () {
      final sent = submitted(const []);
      final added = HandoverPolicy.addIncident(
        actor: ali,
        handover: sent.handover,
        incident: incident('yeni', note: HandoverNote.empty),
      );

      expect(added.item.status, HandoverItemStatus.draft);
      expect(added.handover.pendingItemIds, ['h1_yeni']);
      expect(added.handover.itemCount, 1);
      expect(
        () => HandoverPolicy.submitItem(
            actor: ali, handover: added.handover, item: added.item),
        violates('IK-05'),
      );
      expect(
        () => HandoverPolicy.accept(
            actor: zeynep, handover: added.handover, item: added.item),
        violates('IK-07'),
        reason: 'gönderilmemiş kalem kabul edilemez',
      );
      expect(
        () => HandoverPolicy.addIncident(
            actor: ali, handover: added.handover, incident: incident('yeni')),
        violates('IK-04'),
      );
    });

    test('AC-3.16 kapanan olayın kalemi sonuçlanır (SD-03)', () {
      final step = rejected(submitted([incident('i1')]));
      final settled = HandoverPolicy.settleClosedIncident(
        handover: step.handover,
        item: step.item,
        incident: incident('i1', status: IncidentStatus.closed),
      );

      expect(settled.item.status, HandoverItemStatus.settled);
      expect(settled.handover.pendingItemIds, isEmpty);
      expect(
        () => HandoverPolicy.settleClosedIncident(
            handover: step.handover,
            item: step.item,
            incident: incident('i1')),
        violates('SD-03'),
      );
    });

    test('AC-3.17 gelen nöbetçiyi yalnızca admin, gerekçeyle değiştirir (SD-04)',
        () {
      final sent = submitted([incident('i1')]);
      HandoverCompletion change(AppUser by, AppUser target,
              {String why = reason}) =>
          HandoverPolicy.changeIncoming(
            actor: by,
            handover: sent.handover,
            fromShift: sent.fromShift,
            toShift: shift('sabah', 'zeynep', ShiftStatus.planned),
            newIncoming: target,
            reason: why,
          );

      final changed = change(admin, kemal);
      expect(changed.handover.toUserId, 'kemal');
      expect(changed.toShift.ownerId, 'kemal');
      expect(() => change(kemal, kemal), violates('SD-04'));
      expect(() => change(admin, kemal, why: ''), violates('SD-04'));
      expect(() => change(admin, ali), violates('IK-06'));
      expect(() => change(admin, denetci), violates('IK-02'));
    });
  });
}
