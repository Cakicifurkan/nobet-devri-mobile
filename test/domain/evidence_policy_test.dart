// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/app_user.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/evidence.dart';
import 'package:nobet_devri/domain/policies/evidence_policy.dart';

import '../support/fixtures.dart';

final hash = 'ab' * 32;

Evidence evidence({String? sha, DateTime? collectedAt, bool voided = false}) =>
    Evidence(
      id: 'e1',
      incidentId: 'i',
      name: 'auth.log',
      type: EvidenceType.log,
      sha256: sha ?? hash,
      sourceLocation: 'srv-web-01:/var/log',
      collectedAt: collectedAt ?? t0,
      collectedBy: 'ali',
      voided: voided,
      createdAt: t0,
    );

void main() {
  CustodyEvent add(Evidence e, {AppUser? by, int count = 0}) =>
      EvidencePolicy.add(
        actor: by ?? ali,
        incident: incident('i', evidenceCount: count),
        evidence: e,
        now: t0,
      );

  test('kanıt zincire "alındı" halkasıyla girer (FR-54, FR-55)', () {
    final link = add(evidence());
    expect(link.type, CustodyType.collected);
    expect(link.evidenceId, 'e1');

    expect(() => add(evidence(sha: 'xyz')), violates('FR-54'));
    expect(
      () => add(evidence(collectedAt: t0.add(const Duration(seconds: 1)))),
      violates('FR-54'),
      reason: 'alınma anı gelecekte olamaz',
    );
    expect(() => add(evidence(), count: 50), violates('FR-54'));
    expect(() => add(evidence(), by: zeynep), violates('IK-03'));
  });

  test('AC-4.12 sorumlu değişince zincire tek halka eklenir (IK-21)', () {
    final link = EvidencePolicy.transfer(
      before: incident('i', evidenceCount: 7),
      newOwnerId: 'zeynep',
      actorId: 'zeynep',
      reason: 'Devir teslim kabulü',
    );
    expect(link.fromUserId, 'ali');
    expect(link.toUserId, 'zeynep');
    expect(link.reason, isNotEmpty);
    expect(link.evidenceId, isNull, reason: 'bütün kanıtları kapsar');
    expect(link.covers(evidence()), isTrue);

    expect(
      () => EvidencePolicy.transfer(
          before: incident('i'),
          newOwnerId: 'ali',
          actorId: 'kemal',
          reason: 'x'),
      violates('IK-21'),
    );
  });

  test('sonradan eklenen kanıt, eski devir halkasını taşımaz', () {
    final old = CustodyEvent(
        type: CustodyType.transferred,
        actorId: 'zeynep',
        reason: 'devir',
        at: t0.subtract(const Duration(hours: 1)));
    expect(old.covers(evidence()), isFalse);
  });

  test('AC-4.13 kanıt bir kez, gerekçeyle geçersiz sayılır (IK-22)', () {
    CustodyEvent voiding(Evidence e, String why) => EvidencePolicy.voidEvidence(
        actor: ali, incident: incident('i'), evidence: e, reason: why);

    expect(voiding(evidence(), reason).type, CustodyType.voided);
    expect(() => voiding(evidence(), 'yanlış'), violates('IK-22'));
    expect(() => voiding(evidence(voided: true), reason), violates('IK-22'));
  });

  test('AC-4.14 özet doğrulaması sonucu zincire yazar (FR-58)', () {
    CustodyEvent verify(String computed) => EvidencePolicy.verify(
        actor: ali,
        incident: incident('i'),
        evidence: evidence(),
        computedHash: computed);

    expect(verify(hash.toUpperCase()).type, CustodyType.hashVerified);
    expect(verify('cd' * 32).type, CustodyType.hashMismatch);
    expect(() => verify('kısa'), violates('FR-58'));
  });
}
