// P-3.2, P-4.1
import 'enums.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.status,
    this.email = '',
    this.role,
    this.teamId,
    this.theme = ThemePreference.system,
  });

  final String uid;
  final String displayName;
  final String email;
  final UserStatus status;

  /// Onaylanmamış kullanıcıda boştur.
  final UserRole? role;

  /// admin ve auditor için boştur.
  final String? teamId;
  final ThemePreference theme;

  bool get isActive => status == UserStatus.active;
  bool get isAdmin => role == UserRole.admin;
  bool get isSenior => role == UserRole.seniorAnalyst;
  bool get standsWatch => role?.standsWatch ?? false;

  AppUser withAccess({UserStatus? status, UserRole? role, String? teamId}) =>
      AppUser(
        uid: uid,
        displayName: displayName,
        email: email,
        status: status ?? this.status,
        role: role,
        teamId: teamId,
        theme: theme,
      );
}

/// Merkezi rol tanımı (`roles` koleksiyonu).
class RoleInfo {
  const RoleInfo({
    required this.role,
    required this.label,
    required this.description,
    required this.menu,
  });

  final UserRole role;
  final String label;
  final String description;

  /// Alt menüde görünen ekranların yolları.
  final List<String> menu;
}
