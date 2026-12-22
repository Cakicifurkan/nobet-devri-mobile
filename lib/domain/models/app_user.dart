// P-3.2
import 'enums.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.status,
    this.role,
    this.teamId,
  });

  final String uid;
  final String displayName;
  final UserStatus status;

  /// Onaylanmamış kullanıcıda boştur.
  final UserRole? role;

  /// admin ve auditor için boştur.
  final String? teamId;

  bool get isActive => status == UserStatus.active;
}
