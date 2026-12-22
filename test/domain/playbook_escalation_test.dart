// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/playbook.dart';
import 'package:nobet_devri/domain/models/records.dart';
import 'package:nobet_devri/domain/policies/escalation_policy.dart';
import 'package:nobet_devri/domain/policies/playbook_policy.dart';

import '../support/fixtures.dart';

void main() {
  group('Playbook', () {
    PlaybookRun start(Playbook template) => PlaybookPolicy.start(
        actor: ali, incident: incident('i'), playbook: template, runId: 'r1');
    PlaybookRun finish(PlaybookRun run, int index, {String? skip}) =>
        PlaybookPolicy.finishStep(
            actor: ali,
            incident: incident('i'),
            run: run,
            index: index,
            now: t0,
            skipReason: skip);
    Playbook template(List<String> steps, {bool archived = false}) => Playbook(
        id: 'p1',
        name: 'Oltalama',
        description: '',
        steps: steps,
        archived: archived);

    test('AC-4.15 çalıştırma, şablon değişse de aynı kalır (IK-23)', () {
      final steps = ['Gönderen adresini engelle', 'Kullanıcıyı ara'];
      final run = start(template(steps));
      steps[0] = 'değişti';

      expect(run.steps.first.text, 'Gönderen adresini engelle');
      expect(run.status, RunStatus.running);
      expect(() => start(template(['Adım bir'], archived: true)),
          violates('FR-71'));
    });

    test('AC-4.16 son adım sonuçlanınca çalıştırma tamamlanır (FR-73)', () {
      final run = start(template(['Adım bir', 'Adım iki']));
      final first = finish(run, 0);
      expect(first.status, RunStatus.running);
      expect(first.steps.first.by, 'ali');

      expect(() => finish(first, 1, skip: 'gerek yok'), violates('FR-73'),
          reason: 'atlama gerekçesi en az 20 karakter');
      final done = finish(first, 1, skip: reason);
      expect(done.steps.last.state, StepState.skipped);
      expect(done.status, RunStatus.completed);

      expect(() => finish(first, 0), violates('FR-73'));
      expect(() => finish(done, 0), violates('IK-23'));
      expect(
        () => PlaybookPolicy.abort(
            actor: ali, incident: incident('i'), run: done, reason: reason),
        violates('IK-23'),
      );
    });

    test('şablonu kıdemli ve admin düzenler, çalıştırılmış şablon silinmez', () {
      void save(AppUser by, List<String> steps) => PlaybookPolicy.checkTemplate(
          actor: by, name: 'Oltalama', steps: steps);

      save(kemal, ['Adım bir']);
      save(admin, ['Adım bir']);
      expect(() => save(ali, ['Adım bir']), violates('FR-69'));
      expect(() => save(kemal, []), violates('FR-69'));
      expect(() => save(kemal, List.filled(31, 'Adım')), violates('FR-69'));

      final used = Playbook(
          id: 'p', name: 'x', description: '', steps: ['a'], runCount: 1);
      expect(
          () => PlaybookPolicy.checkDelete(actor: admin, playbook: used),
          violates('FR-70'));
    });
  });

  group('Eskalasyon', () {
    Escalation escalation({
      String id = 'x',
      int rank = 2,
      int waited = 0,
      EscalationKind kind = EscalationKind.manual,
      EscalationStatus status = EscalationStatus.open,
    }) =>
        Escalation(
          id: id,
          incidentId: 'i',
          teamId: 't1',
          kind: kind,
          severityRank: rank,
          status: status,
          reason: reason,
          openedBy: 'ali',
          openedAt: t0.subtract(Duration(minutes: waited)),
        );

    test('AC-4.20 önce önem, sonra bekleme süresi sıralanır (FR-62)', () {
      final list = [
        escalation(id: 'yeni-orta', rank: 2, waited: 1),
        escalation(id: 'eski-orta', rank: 2, waited: 90),
        escalation(id: 'kritik', rank: 4),
      ]..sort(EscalationPolicy.byUrgency);

      expect(list.map((e) => e.id), ['kritik', 'eski-orta', 'yeni-orta']);
    });

    test('geri çekme açana, karar kıdemliye aittir (FR-61, FR-63)', () {
      EscalationPolicy.checkWithdraw(actor: ali, escalation: escalation());
      expect(
        () => EscalationPolicy.checkWithdraw(
            actor: zeynep, escalation: escalation()),
        violates('FR-61'),
      );
      expect(
        () => EscalationPolicy.checkWithdraw(
            actor: ali,
            escalation: escalation(kind: EscalationKind.handoverRejection)),
        violates('FR-61'),
      );

      void decide(AppUser by, Escalation e) => EscalationPolicy.checkDecide(
          actor: by, escalation: e, decision: reason);
      decide(kemal, escalation());
      decide(admin, escalation());
      expect(() => decide(ali, escalation()), violates('FR-63'));
      expect(
        () => decide(
            kemal, escalation(kind: EscalationKind.handoverRejection)),
        violates('IK-10'),
        reason: 'ret, üç karardan biriyle sonuçlanır',
      );
      expect(
        () => decide(kemal, escalation(status: EscalationStatus.decided)),
        violates('FR-63'),
      );
    });

    test('eskalasyonu olayın sorumlusu gerekçeyle açar (FR-60)', () {
      EscalationPolicy.checkOpen(
          actor: ali, incident: incident('i'), reason: reason);
      expect(
        () => EscalationPolicy.checkOpen(
            actor: ali, incident: incident('i'), reason: 'yardım'),
        violates('FR-60'),
      );
    });
  });
}
