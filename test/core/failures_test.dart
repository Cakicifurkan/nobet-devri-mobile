// P-6.1
import 'package:flutter_test/flutter_test.dart';
import 'package:nobet_devri/core/failures.dart';
import 'package:nobet_devri/domain/rule_violation.dart';

void main() {
  test('AC-6.7 kullanıcı teknik hata kodu görmez (KG-12)', () {
    expect(Failure.messageOf(const RuleViolation('IK-08', 'Metni yaz.')),
        'Metni yaz.');
    expect(Failure.messageOf(const OfflineFailure()),
        'Bu işlem için internet gerekli.');
    final unknown = Failure.messageOf(Exception('[firebase/internal] x'));
    expect(unknown, isNot(contains('firebase')));
    expect(unknown, contains('Yeniden dene'));
  });
}
