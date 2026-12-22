// P-6.3 – Kişiler, ekipler ve roller
import 'dart:async';

import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/team.dart';
import '../domain/policies/access_policy.dart';
import '../domain/policies/shift_policy.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/rule_violation.dart';
import '../domain/validation/limits.dart';
import 'mappers.dart';
import 'store.dart';

class FirestoreDirectoryRepository implements DirectoryRepository {
  FirestoreDirectoryRepository(this._store);

  final Store _store;

  @override
  Stream<List<AppUser>> watchPeople(AppUser viewer) {
    final users = _store.db.collection(Col.users);
    if (viewer.isAdmin || viewer.role == UserRole.auditor) {
      return _store.watchQuery(users, toUser);
    }
    // Kurallar sorguyu süzmez; analist için iki izinli sorgu birleştirilir.
    return _merge(
      _store.watchQuery(
          users.where('teamId', isEqualTo: viewer.teamId), toUser),
      _store.watchQuery(
          users.where('role', isEqualTo: UserRole.admin.code), toUser),
    );
  }

  static Stream<List<AppUser>> _merge(
      Stream<List<AppUser>> a, Stream<List<AppUser>> b) {
    late final StreamController<List<AppUser>> out;
    final subs = <StreamSubscription<List<AppUser>>>[];
    List<AppUser>? left, right;
    void emit() {
      if (left != null && right != null) out.add([...left!, ...right!]);
    }

    out = StreamController(
      onListen: () => subs.addAll([
        a.listen((value) {
          left = value;
          emit();
        }, onError: out.addError),
        b.listen((value) {
          right = value;
          emit();
        }, onError: out.addError),
      ]),
      onCancel: () => Future.wait(subs.map((s) => s.cancel())),
    );
    return out.stream;
  }

  @override
  Stream<List<Team>> watchTeams() => _store.watchQuery(
      _store.db.collection(Col.teams).orderBy('name'), toTeam);

  @override
  Stream<List<RoleInfo>> watchRoles() =>
      _store.watchQuery(_store.db.collection(Col.roles), toRole);

  @override
  Future<void> ensureRoles(List<RoleInfo> roles) async {
    final existing =
        await _store.fetch(_store.db.collection(Col.roles), (id, _) => id);
    final missing = roles.where((r) => !existing.contains(r.role.code));
    if (missing.isEmpty) return;
    await _store.run((tx) async {
      for (final r in missing) {
        tx.create(Col.roles, r.role.code, {
          'label': r.label,
          'description': r.description,
          'menu': r.menu,
        });
      }
    });
  }

  @override
  Future<void> updateProfile(
      AppUser user, String displayName, ThemePreference theme) {
    if (!Limits.displayName.accepts(displayName)) {
      throw RuleViolation('FR-14', Limits.displayName.message);
    }
    return _store.run((tx) async {
      tx.update(Col.users, user.uid, {
        'displayName': displayName.trim(),
        'themeMode': theme.code,
        'updatedAt': serverNow,
      });
    });
  }

  @override
  Future<void> approve(
          AppUser actor, AppUser target, UserRole role, String? teamId) =>
      _store.run((tx) async {
        final before = await tx.read(Col.users, target.uid, toUser);
        final after = AccessPolicy.approve(
            actor: actor, target: before, role: role, teamId: teamId);
        _saveAccess(tx, actor, before, after);
        tx.notify(actor, [target.uid], NotificationType.accountApproved,
            title: 'Hesabın onaylandı', route: Screens.dashboard);
      });

  @override
  Future<void> changeAccess(
      AppUser actor, AppUser target, UserRole role, String? teamId) async {
    final work = await _openWork(target);
    await _store.run((tx) async {
      final before = await tx.read(Col.users, target.uid, toUser);
      final after = AccessPolicy.changeAccess(
        actor: actor,
        target: before,
        role: role,
        teamId: teamId,
        openIncidents: work.incidents,
        openShifts: work.shifts,
      );
      if (after.role != before.role || after.teamId != before.teamId) {
        _saveAccess(tx, actor, before, after);
      }
    });
  }

  @override
  Future<void> changeStatus(
      AppUser actor, AppUser target, UserStatus status) async {
    final work = await _openWork(target);
    await _store.run((tx) async {
      final before = await tx.read(Col.users, target.uid, toUser);
      _saveAccess(
        tx,
        actor,
        before,
        AccessPolicy.changeStatus(
          actor: actor,
          target: before,
          status: status,
          openIncidents: work.incidents,
          openShifts: work.shifts,
        ),
      );
    });
  }

  /// SD-19: kişinin üstündeki açık olaylar ve kapanmamış vardiyalar.
  Future<({int incidents, int shifts})> _openWork(AppUser user) async {
    final incidents = await _store.fetch(
        _store.db
            .collection(Col.incidents)
            .where('ownerId', isEqualTo: user.uid),
        toIncident);
    final shifts = await _store.fetch(
        _store.db.collection(Col.shifts).where('ownerId', isEqualTo: user.uid),
        toShift);
    return (
      incidents: incidents.where((i) => i.status.isOpen).length,
      shifts: shifts
          .where((s) =>
              s.status != ShiftStatus.closed &&
              !ShiftPolicy.isMissed(s, DateTime.now()))
          .length,
    );
  }

  void _saveAccess(Tx tx, AppUser actor, AppUser before, AppUser after) {
    final action = before.status != after.status
        ? AuditAction.statusChanged
        : before.role != after.role
            ? AuditAction.roleChanged
            : AuditAction.teamChanged;
    final auditId = tx.audit(
      actor,
      action,
      targetType: 'user',
      targetId: before.uid,
      teamId: after.teamId ?? before.teamId,
      reason: '${before.status.code}/${before.role?.code ?? '-'} -> '
          '${after.status.code}/${after.role?.code ?? '-'}',
    );
    tx.update(Col.users, before.uid, {
      'status': after.status.code,
      'role': after.role?.code,
      'teamId': after.teamId,
      'updatedAt': serverNow,
      'lastAuditId': auditId,
    });
  }

  @override
  Future<void> createTeam(AppUser actor, String name) {
    _checkTeamName(name);
    return _store.run((tx) async {
      tx.create(Col.teams, _store.newId(Col.teams), {
        'name': name.trim(),
        'archived': false,
        'currentShiftId': null,
        'createdAt': serverNow,
      });
    });
  }

  @override
  Future<void> updateTeam(Team team, {String? name, bool? archived}) {
    if (name != null) _checkTeamName(name);
    if (archived == true && team.currentShiftId != null) {
      throw const RuleViolation(
          'FR-17', 'Yürürlükte vardiyası olan ekip arşivlenemez.');
    }
    return _store.run((tx) async {
      tx.update(Col.teams, team.id, {
        if (name != null) 'name': name.trim(),
        if (archived != null) 'archived': archived,
      });
    });
  }

  static void _checkTeamName(String name) {
    if (!Limits.teamName.accepts(name)) {
      throw RuleViolation('FR-15', Limits.teamName.message);
    }
  }
}
