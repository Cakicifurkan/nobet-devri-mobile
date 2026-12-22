// P-4.6
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/domain/models/enums.dart';
import 'package:nobet_devri/domain/models/handover.dart';
import 'package:nobet_devri/domain/models/handover_item.dart';
import 'package:nobet_devri/domain/policies/report_policy.dart';
import 'package:nobet_devri/domain/validation/indicator_parser.dart';
import 'package:nobet_devri/domain/validation/limits.dart';
import 'package:nobet_devri/domain/validation/search_text.dart';

import '../support/fixtures.dart';

void main() {
  group('Rapor', () {
    test('AC-4.21 hesaplanacak kayıt yoksa ortalama yoktur (SD-26)', () {
      final empty = ReportPolicy.summarize(
          incidents: [incident('i')], handovers: const [], items: const []);
      expect(empty.total, 1);
      expect(empty.averageClosing, isNull);
      expect(empty.rejectionRate, isNull);
      expect(empty.averageHandover, isNull);
    });

    test('sayılar, ortalamalar ve ret oranı doğrudur (FR-81, FR-82)', () {
      Duration h(int n) => Duration(hours: n);
      HandoverItem item(HandoverItemStatus status, {String? rejectedBy}) =>
          HandoverItem(
            handoverId: 'h',
            incidentId: 'i',
            incidentTitle: '',
            severity: Severity.low,
            status: status,
            note: fullNote,
            rejectedBy: rejectedBy,
          );
      final summary = ReportPolicy.summarize(
        incidents: [
          incident('a',
              severity: Severity.high,
              status: IncidentStatus.closed,
              openedAt: t0,
              closedAt: t0.add(h(2))),
          incident('b',
              status: IncidentStatus.closed,
              openedAt: t0,
              closedAt: t0.add(h(4))),
          incident('c', severity: Severity.high),
        ],
        handovers: [
          Handover(
            id: 'h',
            teamId: 't1',
            fromShiftId: 'a',
            toShiftId: 'b',
            fromUserId: 'ali',
            toUserId: 'zeynep',
            status: HandoverStatus.completed,
            pendingItemIds: const [],
            itemCount: 0,
            submittedAt: t0,
            completedAt: t0.add(const Duration(minutes: 10)),
          ),
        ],
        items: [
          item(HandoverItemStatus.accepted),
          item(HandoverItemStatus.accepted),
          item(HandoverItemStatus.accepted),
          item(HandoverItemStatus.settled, rejectedBy: 'zeynep'),
          item(HandoverItemStatus.pending), // henüz yanıtlanmadı, sayılmaz
        ],
      );

      expect(summary.bySeverity[Severity.high], 2);
      expect(summary.byStatus[IncidentStatus.closed], 2);
      expect(summary.averageClosing, h(3));
      expect(summary.rejectionRate, 0.25);
      expect(summary.averageHandover, const Duration(minutes: 10));
    });
  });

  group('IOC', () {
    test('AC-4.19 zararsızlaştırılmış değer asıl biçimine döner (FR-66)', () {
      expect(IndicatorParser.parse(IndicatorType.url, 'hxxps://kotu[.]com/a'),
          'https://kotu.com/a');
      expect(IndicatorParser.parse(IndicatorType.domain, 'Kotu[.]COM'),
          'kotu.com');
      expect(IndicatorParser.parse(IndicatorType.ipv4, '10[.]0[.]0[.]1'),
          '10.0.0.1');
      expect(IndicatorParser.parse(IndicatorType.md5, 'AB' * 16), 'ab' * 16);
      expect(
        IndicatorParser.parse(IndicatorType.ipv6, '2001:0DB8:0::1'),
        IndicatorParser.parse(IndicatorType.ipv6, '2001:db8::1'),
        reason: 'aynı adres tek kayıt olur',
      );
    });

    test('AC-4.19 türüne uymayan değer reddedilir (FR-65)', () {
      for (final (type, value) in [
        (IndicatorType.ipv4, '256.1.1.1'),
        (IndicatorType.ipv4, '10.0.0'),
        (IndicatorType.ipv6, '10.0.0.1'),
        (IndicatorType.domain, 'kotu'),
        (IndicatorType.domain, '-kotu.com'),
        (IndicatorType.url, 'ftp://kotu.com'),
        (IndicatorType.url, 'kotu.com'),
        (IndicatorType.sha1, 'ab' * 16),
        (IndicatorType.sha256, 'zz' * 32),
      ]) {
        expect(() => IndicatorParser.parse(type, value), violates('FR-65'),
            reason: '${type.code} $value');
      }
    });
  });

  group('Arama', () {
    test('AC-4.22 I/ı ve İ/i aynı aramada eşleşir (KG-11)', () {
      expect(SearchText.fold('IŞIK'), SearchText.fold('ışık'));
      expect(SearchText.fold('İSTANBUL'), SearchText.fold('istanbul'));
      expect(SearchText.matches('ışık', 'IŞIK sunucusu', ''), isTrue);
      expect(SearchText.matches('ışık sun', 'IŞIK sunucusu', ''), isTrue);
      expect(SearchText.matches('kapı', 'IŞIK sunucusu', ''), isFalse);
      expect(SearchText.matches('oly-7kq', 'x', 'OLY-7KQ2MF'), isTrue);
    });

    test('kelime başları saklanır, sorgudan en uzun kelime gönderilir', () {
      final stored = SearchText.prefixes('Şüpheli oturum', 'OLY-7KQ2MF');
      expect(stored, containsAll(['ot', 'otur', 'oturum', 'şü', '7kq2mf']));
      expect(stored, contains(SearchText.queryToken('oturum şü')));
      expect(SearchText.queryToken(' - '), isNull);
    });
  });

  test('form sınırları boşluğu saymaz (docs/02 bölüm 4)', () {
    expect(Limits.title.check('     '), isNotNull);
    expect(Limits.title.check('Beş harf'), isNull);
    expect(Limits.email('ad@kurum.com'), isNull);
    expect(Limits.email('ad@kurum'), isNotNull);
    expect(Limits.password('sifre123'), isNull);
    expect(Limits.password('sifresifre'), isNotNull);
    expect(Limits.password('12345678'), isNotNull);
  });
}
