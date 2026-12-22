// P-3.1, P-4.1 – docs/02-functional-requirements.md, bölüm 4
/// Bir metin alanının izin verilen karakter aralığı.
class TextRange {
  const TextRange(this.min, this.max, [this.message = '']);

  final int min;
  final int max;

  /// Sınır aşılınca kullanıcının gördüğü metin.
  final String message;

  /// Baştaki ve sondaki boşluk sayılmaz; emoji gibi karakterler tek sayılır.
  bool accepts(String value) {
    final length = value.trim().runes.length;
    return length >= min && length <= max;
  }

  /// Form alanı doğrulaması: uygunsa null, değilse [message].
  String? check(String? value) => accepts(value ?? '') ? null : message;
}

abstract final class Limits {
  static const displayName =
      TextRange(2, 60, 'Ad soyad 2 ile 60 karakter arasında olmalı.');
  static const teamName =
      TextRange(2, 40, 'Ekip adı 2 ile 40 karakter arasında olmalı.');
  static const shiftName =
      TextRange(2, 40, 'Vardiya adı 2 ile 40 karakter arasında olmalı.');
  static const title =
      TextRange(5, 120, 'Başlık 5 ile 120 karakter arasında olmalı.');
  static const description =
      TextRange(10, 2000, 'Açıklama 10 ile 2000 karakter arasında olmalı.');
  static const rootCause =
      TextRange(10, 1000, 'Kök neden 10 ile 1000 karakter arasında olmalı.');
  static const lessons = TextRange(
      10, 1000, 'Çıkarılan ders 10 ile 1000 karakter arasında olmalı.');
  static const comment =
      TextRange(1, 1000, 'Yorum boş olamaz ve 1000 karakteri geçemez.');
  static const summary =
      TextRange(10, 500, 'Durum özeti 10 ile 500 karakter arasında olmalı.');
  static const nextStep =
      TextRange(5, 300, 'Sıradaki adım 5 ile 300 karakter arasında olmalı.');
  static const riskAndCondition = TextRange(10, 300,
      'Yüksek ve kritik olayda beklenen riski yaz (10-300 karakter).');
  static const readBack = TextRange(
      10, 300, 'Sıradaki adımı kendi cümlenle yaz (10-300 karakter).');
  static const reason =
      TextRange(20, 500, 'Gerekçe 20 ile 500 karakter arasında olmalı.');
  static const generalNote =
      TextRange(0, 1000, 'Genel not 1000 karakteri geçemez.');
  static const evidenceName =
      TextRange(2, 120, 'Kanıt adı 2 ile 120 karakter arasında olmalı.');
  static const sourceLocation =
      TextRange(2, 200, 'Kanıtın alındığı yeri yaz.');
  static const assetName =
      TextRange(2, 80, 'Varlık adı 2 ile 80 karakter arasında olmalı.');
  static const playbookName =
      TextRange(3, 80, 'Playbook adı 3 ile 80 karakter arasında olmalı.');
  static const playbookStep =
      TextRange(3, 200, 'Her adım 3 ile 200 karakter arasında olmalı.');

  static const maxOpenIncidents = 50;
  static const maxEvidence = 50;
  static const maxIndicators = 100;
  static const maxAssets = 50;
  static const maxPlaybookSteps = 30;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _hasLetter = RegExp(r'\p{L}', unicode: true);
  static final _hasDigit = RegExp(r'\d');

  static String? email(String? value) =>
      _email.hasMatch((value ?? '').trim())
          ? null
          : 'Geçerli bir e-posta adresi yaz. Örnek: ad@kurum.com';

  static String? password(String? value) {
    final text = value ?? '';
    final ok = text.length >= 8 &&
        _hasLetter.hasMatch(text) &&
        _hasDigit.hasMatch(text);
    return ok
        ? null
        : 'Şifre en az 8 karakter olmalı, bir harf ve bir rakam içermeli.';
  }
}
