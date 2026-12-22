// P-4.2 – Hesap ve ekip erişimi (IK-26, IK-27, IK-28)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../rule_violation.dart';

/// Ekranların rol tablosu: docs/05-ui-ux-guidelines.md, bölüm 2.
abstract final class Screens {
  static const dashboard = '/';
  static const shifts = '/vardiyalar';
  static const handovers = '/devirler';
  static const incidents = '/olaylar';
  static const newIncident = '/olaylar/yeni';
  static const decisions = '/kararlar';
  static const playbooks = '/playbooklar';
  static const notifications = '/bildirimler';
  static const management = '/yonetim';
  static const reports = '/raporlar';
  static const profile = '/profil';

  static String shift(String id) => '$shifts/$id';
  static String prepareHandover(String id) => '$handovers/$id/hazirla';
  static String receiveHandover(String id) => '$handovers/$id/teslim-al';
  static String handover(String id) => '$handovers/$id';
  static String incident(String id) => '$incidents/$id';
  static String evidence(String id) => '$incidents/$id/kanitlar';
  static String playbookRuns(String id) => '$incidents/$id/playbook';
}

abstract final class AccessPolicy {
  /// IK-28: analist kendi ekibini, admin ve denetçi bütün ekipleri görür.
  static bool canReadTeam(AppUser user, String teamId) {
    if (!user.isActive) return false;
    return user.isAdmin ||
        user.role == UserRole.auditor ||
        (user.standsWatch && user.teamId == teamId);
  }

  static void requireTeam(AppUser user, String teamId) {
    if (!canReadTeam(user, teamId)) {
      throw const RuleViolation('IK-28', 'Bu ekibin verisini göremezsin.');
    }
  }

  /// FR-12, FR-13
  static bool canOpen(UserRole role, String path) {
    if (path == Screens.management) return role == UserRole.admin;
    if (path == Screens.decisions) return role != UserRole.auditor;
    if (path == Screens.reports) return role != UserRole.analyst;
    final watchOnly = path == Screens.newIncident ||
        path.endsWith('/hazirla') ||
        path.endsWith('/teslim-al');
    return !watchOnly || role.standsWatch;
  }

  static AppUser approve({
    required AppUser actor,
    required AppUser target,
    required UserRole role,
    required String? teamId,
  }) {
    _requireAdminOver(actor, target);
    if (target.status != UserStatus.pendingApproval) {
      throw const RuleViolation('FR-08', 'Bu başvuru zaten sonuçlandı.');
    }
    return _withRole(target, role, teamId, UserStatus.active);
  }

  static AppUser changeAccess({
    required AppUser actor,
    required AppUser target,
    required UserRole role,
    required String? teamId,
    required int openIncidents,
    required int openShifts,
  }) {
    _requireAdminOver(actor, target);
    _requireNoWork(openIncidents, openShifts);
    return _withRole(target, role, teamId, target.status);
  }

  static AppUser changeStatus({
    required AppUser actor,
    required AppUser target,
    required UserStatus status,
    int openIncidents = 0,
    int openShifts = 0,
  }) {
    _requireAdminOver(actor, target);
    if (status == UserStatus.pendingApproval || status == target.status) {
      throw const RuleViolation('FR-11', 'Hesap zaten bu durumda.');
    }
    if (status == UserStatus.disabled) {
      _requireNoWork(openIncidents, openShifts);
      return target.withAccess(
          status: status, role: target.role, teamId: target.teamId);
    }
    final role = target.role;
    if (role == null) {
      throw const RuleViolation('FR-11', 'Önce rol seç.');
    }
    return _withRole(target, role, target.teamId, status);
  }

  /// IK-27: silme yolu bilerek yoktur; çağrılırsa neden olmadığı söylenir.
  static Never deleteUser() => throw const RuleViolation(
      'IK-27', 'Kullanıcı silinmez. Hesabı pasifleştirebilirsin.');

  static AppUser _withRole(
      AppUser target, UserRole role, String? teamId, UserStatus status) {
    if (role.standsWatch && (teamId == null || teamId.isEmpty)) {
      throw const RuleViolation('FR-08', 'Analistler için ekip seçilmeli.');
    }
    return target.withAccess(
        status: status, role: role, teamId: role.standsWatch ? teamId : null);
  }

  static void _requireAdminOver(AppUser actor, AppUser target) {
    if (!actor.isActive || !actor.isAdmin) {
      throw const RuleViolation(
          'FR-10', 'Kullanıcıları yalnızca yönetici değiştirebilir.');
    }
    if (actor.uid == target.uid) {
      throw const RuleViolation(
          'IK-26', 'Kendi rolünü, ekibini ve durumunu değiştiremezsin.');
    }
  }

  static void _requireNoWork(int openIncidents, int openShifts) {
    if (openIncidents > 0) {
      throw RuleViolation('SD-19',
          'Önce $openIncidents açık olayını devretmesi gerekiyor.');
    }
    if (openShifts > 0) {
      throw RuleViolation('SD-19',
          'Üstünde $openShifts vardiya var. Önce vardiyaları başkasına ver.');
    }
  }
}
