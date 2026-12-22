// P-4.4 – IOC değeri (FR-65, FR-66)
import '../models/enums.dart';
import '../rule_violation.dart';

abstract final class IndicatorParser {
  static const message =
      'Değer, seçtiğin türe uymuyor. Türü ya da değeri kontrol et.';

  static final _domain = RegExp(
      r'^(?=.{4,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$');
  static final _hex = RegExp(r'^[0-9a-f]+$');

  /// Güvenlik raporlarında bağlantılar tıklanmasın diye "hxxp" ve "[.]" ile
  /// yazılır. Aynı gösterge iki kayıt olmasın diye asıl biçimine çevrilir.
  static String refang(String raw) {
    var value = raw.trim();
    value = value.replaceAll(RegExp(r'\[\.\]|\(\.\)|\{\.\}|\[dot\]',
        caseSensitive: false), '.');
    value = value.replaceAll('[:]', ':').replaceAll('[://]', '://');
    return value.replaceFirstMapped(
        RegExp(r'^hxxp(s?)://', caseSensitive: false),
        (m) => 'http${m[1]!.toLowerCase()}://');
  }

  /// Normalleştirilmiş değeri döndürür; türüne uymuyorsa ihlal fırlatır.
  static String parse(IndicatorType type, String raw) {
    final value = refang(raw);
    final result = switch (type) {
      IndicatorType.ipv4 => _ipv4(value),
      IndicatorType.ipv6 => _ipv6(value),
      IndicatorType.domain => _matches(_domain, value.toLowerCase()),
      IndicatorType.url => _url(value),
      IndicatorType.md5 => _hash(value, 32),
      IndicatorType.sha1 => _hash(value, 40),
      IndicatorType.sha256 => _hash(value, 64),
    };
    if (result == null) throw const RuleViolation('FR-65', message);
    return result;
  }

  static String? _matches(RegExp pattern, String value) =>
      pattern.hasMatch(value) ? value : null;

  static String? _hash(String value, int length) {
    final lower = value.toLowerCase();
    return lower.length == length && _hex.hasMatch(lower) ? lower : null;
  }

  static String? _ipv4(String value) {
    try {
      final bytes = Uri.parseIPv4Address(value);
      final canonical = bytes.join('.');
      return canonical == value ? canonical : null;
    } on FormatException {
      return null;
    }
  }

  static String? _ipv6(String value) {
    try {
      final bytes = Uri.parseIPv6Address(value);
      // Uri, adresi kısaltılmış tek biçime getirir: aynı adres aynı metin olur.
      return Uri(host: '[${_groups(bytes)}]').host;
    } on FormatException {
      return null;
    }
  }

  static String _groups(List<int> bytes) => [
        for (var i = 0; i < 16; i += 2)
          (bytes[i] << 8 | bytes[i + 1]).toRadixString(16),
      ].join(':');

  static String? _url(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || value.length > 2000) return null;
    final ok = (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        !value.contains(' ');
    return ok ? uri.toString() : null;
  }
}
