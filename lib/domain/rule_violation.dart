// P-3.1
/// Bir iş kuralı bozulduğunda fırlatılır.
///
/// [rule] gereksinim dokümanındaki kural kodudur (ör. "IK-08"),
/// [message] kullanıcıya gösterilecek metindir.
class RuleViolation implements Exception {
  const RuleViolation(this.rule, this.message);

  final String rule;
  final String message;

  @override
  String toString() => '$rule: $message';
}
