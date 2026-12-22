// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/team.dart';

/// Oturumun o anki durumu.
sealed class Session {
  const Session();
}

class SessionLoading extends Session {
  const SessionLoading();
}

class SignedOut extends Session {
  const SignedOut([this.notice]);

  /// SD-21: hesap kapatıldıysa giriş ekranında gösterilecek metin.
  final String? notice;
}

class WaitingApproval extends Session {
  const WaitingApproval(this.user);
  final AppUser user;
}

class SignedIn extends Session {
  const SignedIn(this.user);
  final AppUser user;
}

abstract interface class AuthRepository {
  Stream<Session> watchSession();

  /// Sunucuyla bağlantı kopunca false (SD-12).
  Stream<bool> watchOnline();
  Future<void> signIn({required String email, required String password});
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset(String email);

  /// KG-08: oturumla birlikte cihazdaki önbellek de silinir.
  Future<void> signOut();
}

abstract interface class DirectoryRepository {
  /// Kullanıcının görebildiği kişiler: ekibi ve yöneticiler ya da herkes.
  Stream<List<AppUser>> watchPeople(AppUser viewer);
  Stream<List<Team>> watchTeams();
  Stream<List<RoleInfo>> watchRoles();

  /// İlk admin girişinde rol tanımlarını yazar; varsa dokunmaz.
  Future<void> ensureRoles(List<RoleInfo> roles);

  Future<void> updateProfile(
      AppUser user, String displayName, ThemePreference theme);
  Future<void> approve(
      AppUser actor, AppUser target, UserRole role, String? teamId);
  Future<void> changeAccess(
      AppUser actor, AppUser target, UserRole role, String? teamId);
  Future<void> changeStatus(AppUser actor, AppUser target, UserStatus status);

  Future<void> createTeam(AppUser actor, String name);
  Future<void> updateTeam(Team team, {String? name, bool? archived});
}
