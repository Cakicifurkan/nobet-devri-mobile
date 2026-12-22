// P-6.1 – docs/03-technical-architecture.md, bölüm 6
import '../domain/rule_violation.dart';

/// Kullanıcıya gösterilecek, teknik kod içermeyen hata.
sealed class Failure implements Exception {
  const Failure(this.message);
  final String message;

  /// Ekranların tek giriş noktası: her hatadan gösterilecek metni üretir.
  static String messageOf(Object error) => switch (error) {
        RuleViolation(:final message) => message,
        Failure(:final message) => message,
        _ => const UnknownFailure().message,
      };

  @override
  String toString() => message;
}

class PermissionFailure extends Failure {
  const PermissionFailure()
      : super('Bu işlem için yetkin yok ya da kayıt az önce değişti. '
            'Ekranı yenile.');
}

class OfflineFailure extends Failure {
  const OfflineFailure() : super('Bu işlem için internet gerekli.');
}

class TimeoutFailure extends Failure {
  const TimeoutFailure()
      : super('Yanıt gelmedi. Durumu kontrol edip yeniden dene.');
}

class NotFoundFailure extends Failure {
  const NotFoundFailure()
      : super('Kayıt bulunamadı. Silinmiş ya da taşınmış olabilir.');
}

class UnknownFailure extends Failure {
  const UnknownFailure() : super('Beklenmeyen bir sorun oldu. Yeniden dene.');
}

class SignInFailure extends Failure {
  /// FR-03, TH-11: e-postanın kayıtlı olup olmadığı söylenmez.
  const SignInFailure() : super('E-posta ya da şifre yanlış.');
  const SignInFailure.tooMany()
      : super('Çok fazla deneme yapıldı. Birkaç dakika sonra yeniden dene.');
  const SignInFailure.register()
      : super('Bu bilgilerle kayıt yapılamadı. Hesabın varsa giriş yap.');
}
