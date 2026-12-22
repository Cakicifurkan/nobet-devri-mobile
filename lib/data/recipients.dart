// P-6.5 – Bildirimin kime gideceği (FR-75, SD-07)
import '../domain/models/app_user.dart';
import '../domain/models/enums.dart';
import '../domain/models/handover_item.dart';
import 'mappers.dart';
import 'store.dart';

class Recipients {
  Recipients(this._store);

  final Store _store;

  Future<List<String>> admins() => _ids('role', UserRole.admin.code);

  Future<List<String>> seniors(String teamId) async {
    final team = await _users('teamId', teamId);
    return [
      for (final u in team)
        if (u.isActive && u.isSenior) u.uid,
    ];
  }

  /// Kararı verebilecek kıdemli analistler; hiçbiri uygun değilse yöneticiler.
  Future<List<String>> judges(HandoverItem item, AppUser incoming) async {
    final all = await seniors(incoming.teamId!);
    final eligible = all.where((uid) => uid != incoming.uid).toList();
    return eligible.isEmpty ? admins() : eligible;
  }

  Future<List<AppUser>> _users(String field, String value) => _store.fetch(
      _store.db.collection(Col.users).where(field, isEqualTo: value), toUser);

  Future<List<String>> _ids(String field, String value) async => [
        for (final u in await _users(field, value))
          if (u.isActive) u.uid,
      ];
}
