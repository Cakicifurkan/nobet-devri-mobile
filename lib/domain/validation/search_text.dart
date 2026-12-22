// P-4.5 – Türkçe arama metni (FR-52, KG-11)
abstract final class SearchText {
  static const _maxPrefix = 15;

  /// Dart'ın toLowerCase'i "I" harfini "i", "İ" harfini iki karakter yapar.
  /// Aramada I, ı, İ ve i aynı sayılır: "IŞIK", "ışık" ile eşleşir.
  static String fold(String value) => value
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .toLowerCase()
      .replaceAll('ı', 'i')
      .trim();

  static List<String> words(String value) => fold(value)
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.isNotEmpty)
      .toList();

  /// Firestore metin araması yapamaz. Her kelimenin baş parçaları saklanır,
  /// böylece "otur" yazınca "Oturum" bulunur.
  static List<String> prefixes(String title, String code) {
    final result = <String>{};
    for (final word in [...words(title), ...words(code)]) {
      final runes = word.runes.toList();
      final last = runes.length < _maxPrefix ? runes.length : _maxPrefix;
      for (var n = 2; n <= last; n++) {
        result.add(String.fromCharCodes(runes.take(n)));
      }
    }
    return result.toList();
  }

  /// Sunucuya gönderilecek tek parça: sorgudaki en uzun kelime.
  static String? queryToken(String query) {
    final all = words(query).where((w) => w.runes.length >= 2).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    if (all.isEmpty) return null;
    return String.fromCharCodes(all.first.runes.take(_maxPrefix));
  }

  /// Sorgudaki her kelime, başlıktaki ya da numaradaki bir kelimenin başı mı?
  static bool matches(String query, String title, String code) {
    final target = [...words(title), ...words(code)];
    return words(query).every((q) => target.any((t) => t.startsWith(q)));
  }
}
