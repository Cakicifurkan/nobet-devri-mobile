// P-3.1 – docs/02-functional-requirements.md, bölüm 4
/// Bir metin alanının izin verilen karakter aralığı.
class TextRange {
  const TextRange(this.min, this.max);

  final int min;
  final int max;

  /// Baştaki ve sondaki boşluk sayılmaz; emoji gibi karakterler tek sayılır.
  bool accepts(String value) {
    final length = value.trim().runes.length;
    return length >= min && length <= max;
  }
}

abstract final class Limits {
  static const summary = TextRange(10, 500);
  static const nextStep = TextRange(5, 300);
  static const riskAndCondition = TextRange(10, 300);
  static const readBack = TextRange(10, 300);
  static const reason = TextRange(20, 500);
  static const generalNote = TextRange(0, 1000);
  static const maxOpenIncidents = 50;
}
