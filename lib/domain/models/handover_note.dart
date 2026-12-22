// P-3.2 – Canlı devir notu ve kalem içeriği aynı üç alandan oluşur.
import '../validation/limits.dart';
import 'enums.dart';

class HandoverNote {
  const HandoverNote({
    this.summary = '',
    this.nextStep = '',
    this.riskAndCondition = '',
  });

  static const empty = HandoverNote();

  final String summary;
  final String nextStep;
  final String riskAndCondition;

  /// IK-05: önemine göre zorunlu alanların hepsi dolu mu?
  bool isCompleteFor(Severity severity) {
    if (!Limits.summary.accepts(summary)) return false;
    if (!Limits.nextStep.accepts(nextStep)) return false;
    if (severity.needsReadBack) {
      return Limits.riskAndCondition.accepts(riskAndCondition);
    }
    return riskAndCondition.trim().isEmpty ||
        Limits.riskAndCondition.accepts(riskAndCondition);
  }
}
